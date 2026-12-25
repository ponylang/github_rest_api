use "json"
use "promises"
use req = "request"
use ut = "uri/template"

class val CommitSummary
  """
  A GitHub commit summary returned by a commit list endpoint, holding its SHA,
  nested git commit data (author, committer, message, URL), and API/web URLs.
  Commit list endpoints omit changed files; call `get_commit` to fetch the
  full `Commit` with its paginated `files`. You can also list pull requests
  associated with the commit through `get_pull_requests`.

  If you construct a commit summary or convert JSON yourself, use a trusted
  `url`. If your credentials include a token, `get_commit` sends that token
  to `url` and `get_pull_requests` sends it to `url + "/pulls"`.
  """
  let _creds: req.Credentials
  let sha: String
  let git_commit: GitCommit
  let url: String
  let html_url: String
  let comments_url: String

  new val create(
    creds: req.Credentials,
    sha': String,
    git_commit': GitCommit,
    url': String,
    html_url': String,
    comments_url': String)
  =>
    """
    Creates a `CommitSummary`. Pass a trusted `url'`; if `creds` includes a
    token, `get_commit` sends that token to `url'` and `get_pull_requests`
    sends it to `url' + "/pulls"`.
    """
    _creds = creds
    sha = sha'
    git_commit = git_commit'
    url = url'
    html_url = html_url'
    comments_url = comments_url'

  fun get_commit(): Promise[CommitOrError] =>
    """
    Fetches the full `Commit` (including its first page of changed `files`) at
    this commit summary's `url`.
    """
    GetCommit.by_url(url, _creds)

  fun get_pull_requests(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequest] | req.RequestError)]
  =>
    """
    Lists pull requests associated with this commit as a paginated list.
    GitHub returns merged pull requests that introduced the commit; when the
    commit is not on the default branch, GitHub also includes open pull
    requests associated with the commit. When `per_page` is `None`, GitHub
    uses its default page size of 30. Use `MakePerPage` to set a different
    page size, and call `next_page()` on the returned list to fetch later
    pages. A null `base.user` causes `ConversionFailed` for the page.
    """
    _GetPaginatedPullRequests(url + "/pulls", _creds, per_page)

primitive CommitSummaryJSONConverter is req.JSONConverter[CommitSummary]
  """
  Converts a JSON object from a commit list endpoint into a `CommitSummary`.

  Use trusted JSON when supplying credentials with a token. Calling
  `get_commit` on the returned `CommitSummary` sends that token to `url`, and
  calling `get_pull_requests` sends it to `url + "/pulls"`.
  """
  fun apply(json: JSONNav, creds: req.Credentials): CommitSummary ? =>
    """
    Builds a `CommitSummary` from its JSON representation.
    """
    let sha = json("sha").as_string()?
    let git_commit = GitCommitJSONConverter(json("commit"), creds)?
    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let comments_url = json("comments_url").as_string()?

    CommitSummary(creds, sha, git_commit, url, html_url, comments_url)

primitive GetRepositoryCommits
  """
  Lists commits in a repository as a paginated list of `CommitSummary` objects.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    sha: String = "",
    path: String = "",
    author: String = "",
    committer: String = "",
    since: String = "",
    until': String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
  =>
    """
    Lists commits in `owner`/`repo` as a paginated list. Each filter omits its
    query parameter when empty:

    - `sha`: Branch name, tag name, or commit SHA to start listing from
      (defaults to the repository's default branch).
    - `path`: Only return commits containing this file path.
    - `author`: GitHub username or email address of the commit author.
    - `committer`: GitHub username or email address of the committer.
    - `since`: Only return commits on or after this ISO 8601 timestamp
      (`YYYY-MM-DDTHH:MM:SSZ`).
    - `until'`: Only return commits on or before this ISO 8601 timestamp
      (`YYYY-MM-DDTHH:MM:SSZ`; maps to GitHub's `until` query parameter).

    When `per_page` is `None`, GitHub uses its default page size of 30. Use
    `MakePerPage` to set a different page size, and call `next_page()` on the
    returned list to fetch later pages. Passing `""`, `"."`, or `".."` for
    `owner` or `repo` resolves the returned promise to `InvalidURL` without
    opening a connection.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      sha,
      path,
      author,
      committer,
      since,
      until',
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    sha: String = "",
    path: String = "",
    author: String = "",
    committer: String = "",
    since: String = "",
    until': String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
  =>
    match \exhaustive\ _CommitListURL.repo_url(base_url, owner, repo)
    | let u: String =>
      _list(u, creds, sha, path, author, committer, since, until', per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[CommitSummary] | req.RequestError)] .> apply(e)
    end

  fun _list(
    url: String,
    creds: req.Credentials,
    sha: String = "",
    path: String = "",
    author: String = "",
    committer: String = "",
    since: String = "",
    until': String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
  =>
    let query =
      _CommitListQueryParams(
        sha, path, author, committer, since, until', per_page)
    _GetPaginatedList[CommitSummary](
      url + query, CommitSummaryJSONConverter, creds)

primitive GetPullRequestCommits
  """
  Lists commits on a pull request as a paginated list of `CommitSummary`
  objects.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
  =>
    """
    Lists commits on pull request `number` in `owner`/`repo` as a paginated
    list. GitHub returns at most 250 commits from this endpoint. When
    `per_page` is `None`, GitHub uses its default page size of 30. Use
    `MakePerPage` to set a different page size, and call `next_page()` on the
    returned list to fetch later pages. Passing `""`, `"."`, or `".."` for
    `owner` or `repo` resolves the returned promise to `InvalidURL` without
    opening a connection.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
  =>
    match \exhaustive\
      _CommitListURL.pull_request_url(base_url, owner, repo, number)
    | let u: String =>
      _GetPaginatedList[CommitSummary](
        u, CommitSummaryJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[CommitSummary] | req.RequestError)] .> apply(e)
    end

primitive _CommitListURL
  fun repo_url(
    base_url: String,
    owner: String,
    repo: String)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/commits")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun pull_request_url(
    base_url: String,
    owner: String,
    repo: String,
    number: I64)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/pulls{/number}/commits")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

primitive _CommitListQueryParams
  fun apply(
    sha: String = "",
    path: String = "",
    author: String = "",
    committer: String = "",
    since: String = "",
    until': String = "",
    per_page: (PerPage | None) = None)
    : String val
  =>
    let params =
      recover val
        let p = Array[(String, String)]
        if sha.size() > 0 then p.push(("sha", sha)) end
        if path.size() > 0 then p.push(("path", path)) end
        if author.size() > 0 then p.push(("author", author)) end
        if committer.size() > 0 then p.push(("committer", committer)) end
        if since.size() > 0 then p.push(("since", since)) end
        if until'.size() > 0 then p.push(("until", until')) end
        match \exhaustive\ per_page
        | let n: PerPage => p.push(("per_page", n().string()))
        | None => None
        end
        p
      end
    req.QueryParams(params)
