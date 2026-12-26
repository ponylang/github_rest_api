use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type CommitComparisonOrError is (CommitComparison | req.RequestError)

class val CommitComparison
  """
  Compares a head ref with a base ref. Known values for `status` are
  `ahead`, `behind`, `diverged`, and `identical`. The counts describe the
  entire comparison.
  `commits` lists commits reachable from the head but not the base, in
  chronological order. Call `commits.next_page()` to fetch the next page.
  Keep this comparison for `files`. GitHub includes up to 300 changed files
  for the entire comparison on the first page only.

  A page with a different `permalink_url` causes `ConversionFailed`. GitHub
  can abbreviate SHAs in that URL. Use full commit SHAs for both refs if you
  need a stable comparison across pages.

  If you supply a token, commit summary methods send it to URLs from the
  JSON. Page requests send it to the links in the `Link` header.
  """
  let url: String
  let html_url: String
  let permalink_url: String
  let diff_url: String
  let patch_url: String
  let status: String
  let ahead_by: I64
  let behind_by: I64
  let total_commits: I64
  let base_commit: CommitSummary
  let merge_base_commit: CommitSummary
  let commits: PaginatedList[CommitSummary]
  let files: Array[CommitFile] val

  new val create(
    url': String,
    html_url': String,
    permalink_url': String,
    diff_url': String,
    patch_url': String,
    status': String,
    ahead_by': I64,
    behind_by': I64,
    total_commits': I64,
    base_commit': CommitSummary,
    merge_base_commit': CommitSummary,
    commits': PaginatedList[CommitSummary],
    files': Array[CommitFile] val)
  =>
    """
    Supply the first page of commits and the counts and files for the same
    comparison. Use trusted commit summaries and pagination URLs when you
    supply a token.
    """
    url = url'
    html_url = html_url'
    permalink_url = permalink_url'
    diff_url = diff_url'
    patch_url = patch_url'
    status = status'
    ahead_by = ahead_by'
    behind_by = behind_by'
    total_commits = total_commits'
    base_commit = base_commit'
    merge_base_commit = merge_base_commit'
    commits = commits'
    files = files'

primitive CompareCommits
  """
  Compares two branches, tags, or commit SHAs in a repository network.
  """
  fun apply(
    owner: String,
    repo: String,
    base: String,
    head: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[CommitComparisonOrError]
  =>
    """
    Compares `head` with `base`. Use `owner:branch` for a branch in a fork.
    By default this requests page one to avoid GitHub's unpaged limit of
    250 commits. Use `MakePerPage` to set the number of commits per page.
    Each file needs a string `sha`. Each commit needs a name and email in
    both `commit.author` and `commit.committer`. Missing or null values cause
    `ConversionFailed`. An empty string, `.`, or `..` for the owner, repository,
    or either ref causes `InvalidURL` before a connection opens.
    """
    _apply_at(
      "https://api.github.com", owner, repo, base, head, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    base: String,
    head: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[CommitComparisonOrError]
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL =>
      return Promise[CommitComparisonOrError] .> apply(e)
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL =>
      return Promise[CommitComparisonOrError] .> apply(e)
    end
    match \exhaustive\ ut.URITemplateParse(base_url + "/repos{/owner}{/repo}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      _from_template(
        tpl.expand(vars) + "/compare/{base}...{head}",
        base,
        head,
        creds,
        per_page)
    | let e: ut.URITemplateParseError =>
      Promise[CommitComparisonOrError] .> apply(req.InvalidURL(e.message))
    end

  fun _from_template(
    template: String,
    base: String,
    head: String,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[CommitComparisonOrError]
  =>
    let p = Promise[CommitComparisonOrError]
    match _ValidPathSegment.check("Base", base)
    | let e: req.InvalidURL => return p .> apply(e)
    end
    match _ValidPathSegment.check("Head", head)
    | let e: req.InvalidURL => return p .> apply(e)
    end
    match \exhaustive\ ut.URITemplateParse(template)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("base", base)
        .> set("head", head)
      let url: String val = tpl.expand(vars)
      if url.contains("?") or url.contains("#") or
        (url == tpl.expand(ut.URITemplateVariables .> set("base", base))) or
        (url == tpl.expand(ut.URITemplateVariables .> set("head", head)))
      then
        return p .> apply(req.InvalidURL(
          "Expected base and head in a URL without query or fragment"))
      end
      let query =
        match \exhaustive\ per_page
        | let n: PerPage => "?per_page=" + n().string()
        | None => "?page=1"
        end
      req.LinkedJSONRequester(creds, url + query, _ComparisonReceiver(p))
      p
    | let e: ut.URITemplateParseError =>
      p .> apply(req.InvalidURL(e.message))
    end

actor _ComparisonReceiver is req.LinkedResultReceiver
  let _p: Promise[CommitComparisonOrError]

  new create(p: Promise[CommitComparisonOrError]) =>
    _p = p

  be success(json: JSONNav, link_header: String, creds: req.Credentials) =>
    try
      _p(CommitComparisonJSONConverter(json, link_header, creds)?)
    else
      _p(req.ConversionFailed)
    end

  be failure(err: req.RequestError) =>
    _p(err)

primitive CommitComparisonJSONConverter
  """
  Converts the first page of a GitHub comparison. Supply trusted JSON and
  a trusted `Link` header. If you supply a token, commit summary methods
  send it to URLs from the JSON. Pagination sends it to the link targets.
  """
  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : CommitComparison ?
  =>
    """
    Requires the first page's `files` array and a string `sha` on each file.
    Both `commit.author` and `commit.committer` must have a name and email.
    """
    let permalink = json("permalink_url").as_string()?
    let files = recover trn Array[CommitFile] end
    for f in json("files").as_array()?.values() do
      files.push(CommitFileJSONConverter(JSONNav(f), creds)?)
    end
    CommitComparison(
      json("url").as_string()?,
      json("html_url").as_string()?,
      permalink,
      json("diff_url").as_string()?,
      json("patch_url").as_string()?,
      json("status").as_string()?,
      json("ahead_by").as_i64()?,
      json("behind_by").as_i64()?,
      json("total_commits").as_i64()?,
      CommitSummaryJSONConverter(json("base_commit"), creds)?,
      CommitSummaryJSONConverter(json("merge_base_commit"), creds)?,
      _ComparisonPage(permalink)(json, link_header, creds)?,
      consume files)

class val _ComparisonPage is _PageJSONConverter[CommitSummary]
  let _permalink: String

  new val create(permalink: String) =>
    _permalink = permalink

  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : PaginatedList[CommitSummary] ?
  =>
    if json("permalink_url").as_string()? != _permalink then error end
    let commits = recover trn Array[CommitSummary] end
    for c in json("commits").as_array()?.values() do
      commits.push(CommitSummaryJSONConverter(JSONNav(c), creds)?)
    end
    (let prev, let next) = _ExtractPaginationLinks(link_header)
    PaginatedList[CommitSummary]._from_page(
      creds, _ComparisonPage(_permalink), consume commits, prev, next)
