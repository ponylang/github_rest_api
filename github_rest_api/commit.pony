use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type CommitOrError is (Commit | req.RequestError)

class val Commit
  """
  A GitHub commit, containing its SHA, changed files, and nested git commit
  data (author, committer, message).

  GitHub returns a commit's changed files in pages of up to 300 and lists no
  more than 3000 of them, so when the pages hold 3000 files in total, the
  commit can have more that GitHub does not list. `files` holds one page;
  from `GetCommit.apply` and `Repository.get_commit` it is the first. Call
  `next_page()` on each page until it returns `None` to get the rest.

  When the response to `next_page()` or `prev_page()` holds a different
  commit, the Promise resolves to `ConversionFailed`. This happens when the
  commit was fetched by a branch or tag name that moved to another commit
  between pages.
  """
  let _creds: req.Credentials
  let sha: String
  let files: PaginatedList[CommitFile]
  let git_commit: GitCommit
  let url: String
  let html_url: String
  let comments_url: String

  new val create(creds: req.Credentials,
    sha': String,
    files': PaginatedList[CommitFile],
    git_commit': GitCommit,
    url': String,
    html_url': String,
    comments_url': String)
  =>
    _creds = creds
    sha = sha'
    files = files'
    git_commit = git_commit'
    url = url'
    html_url = html_url'
    comments_url = comments_url'

primitive GetCommit
  """
  Fetches a single commit by owner, repo, and SHA. The commit's `files` holds
  the first page of its changed files; `files.next_page()` fetches the next.
  """
  fun apply(owner: String,
    repo: String,
    sha: String,
    creds: req.Credentials): Promise[CommitOrError]
  =>
    _apply_at("https://api.github.com", owner, repo, sha, creds)

  fun _apply_at(base_url: String,
    owner: String,
    repo: String,
    sha: String,
    creds: req.Credentials): Promise[CommitOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/commits{/sha}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("sha", sha)
      let u: String val = tpl.expand(vars)
      by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[CommitOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials): Promise[CommitOrError]
  =>
    """
    Fetches a commit by its full API URL. The commit's `files` holds the page
    of changed files that the response holds.
    """
    let p = Promise[CommitOrError]
    req.LinkedJSONRequester(creds, url, _CommitResultReceiver(p))
    p

actor _CommitResultReceiver is req.LinkedResultReceiver
  """
  Converts a commit response and its `Link` header into a `Commit` and
  fulfills the Promise with it, or with a `RequestError`.
  """
  let _p: Promise[CommitOrError]

  new create(p: Promise[CommitOrError]) =>
    _p = p

  be success(json: JSONNav, link_header: String, creds: req.Credentials) =>
    try
      _p(CommitJSONConverter(json, link_header, creds)?)
    else
      _p(req.ConversionFailed)
    end

  be failure(err: req.RequestError) =>
    _p(err)

primitive CommitJSONConverter
  """
  Converts a JSON object from the commits API, and the response's `Link`
  header, into a `Commit`.
  """
  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : Commit ?
  =>
    """
    Parses the JSON representation of a commit. `files` holds the files in
    `json`. `files.prev_page()` and `files.next_page()` follow the `prev` and
    `next` targets in `link_header`, fetch the commit again, and send
    `creds`. When the commit they fetch has a different SHA, their Promise
    resolves to `ConversionFailed`.
    """
    let sha = json("sha").as_string()?
    let files = _CommitFilesPageConverter(sha)(json, link_header, creds)?

    let git_commit =
      GitCommitJSONConverter(json("commit"), creds)?
    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let comments_url = json("comments_url").as_string()?

    Commit(
      creds,
      sha,
      files,
      git_commit,
      url,
      html_url,
      comments_url)

class val _CommitFilesPageConverter is _PageJSONConverter[CommitFile]
  """
  Builds a page of the changed files of the commit with SHA `sha` from a
  commit object, which holds them in its `files` field. Raises when the
  object is a different commit: a `Link` target names the ref the request
  used, such as a branch, and the branch can move between pages.
  """
  let _sha: String

  new val create(sha: String) =>
    _sha = sha

  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : PaginatedList[CommitFile] ?
  =>
    if json("sha").as_string()? != _sha then error end
    let files = recover trn Array[CommitFile] end
    for f in json("files").as_array()?.values() do
      files.push(CommitFileJSONConverter(JSONNav(f), creds)?)
    end
    (let prev, let next) = _ExtractPaginationLinks(link_header)
    PaginatedList[CommitFile]._from_page(
      creds, _CommitFilesPageConverter(_sha), consume files, prev, next)
