use "json"
use "promises"
use req = "request"
use ut = "uri/template"

class val Tag
  """
  A GitHub repository tag, holding its name, target commit SHA and API URL,
  and archive download URLs (`zipball_url` and `tarball_url`). Call
  `get_commit` to fetch the full `Commit` at `commit_url`.

  If you construct a tag or convert JSON yourself, use a trusted
  `commit_url`. If your credentials include a token, `get_commit` sends that
  token to `commit_url`.

  If you download `zipball_url` or `tarball_url` outside this library for a
  private repository, GitHub responds with a cross-origin redirect to a
  download host; do not forward the `Authorization` header across that
  redirect.
  """
  let _creds: req.Credentials
  let name: String
  let commit_sha: String
  let commit_url: String
  let zipball_url: String
  let tarball_url: String

  new val create(
    creds: req.Credentials,
    name': String,
    commit_sha': String,
    commit_url': String,
    zipball_url': String,
    tarball_url': String)
  =>
    """
    Creates a `Tag`. Pass a trusted `commit_url'`; if `creds` includes a
    token, `get_commit` sends that token to `commit_url'`.
    """
    _creds = creds
    name = name'
    commit_sha = commit_sha'
    commit_url = commit_url'
    zipball_url = zipball_url'
    tarball_url = tarball_url'

  fun get_commit(): Promise[CommitOrError] =>
    """
    Fetches the full `Commit` at this tag's `commit_url`.
    """
    GetCommit.by_url(commit_url, _creds)

primitive GetRepositoryTags
  """
  Lists tags in a repository as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Tag] | req.RequestError)]
  =>
    """
    Lists tags in `owner`/`repo` as a paginated list. When `per_page` is
    `None`, GitHub uses its default page size of 30. Use `MakePerPage` to set
    a different page size, and call `next_page()` on the returned list to
    fetch later pages. Passing `""`, `"."`, or `".."` for `owner` or `repo`
    resolves the returned promise to `InvalidURL` without opening a
    connection.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Tag] | req.RequestError)]
  =>
    match \exhaustive\ _TagURL.list_url(base_url, owner, repo)
    | let u: String =>
      _GetPaginatedList[Tag](u, TagJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Tag] | req.RequestError)] .> apply(e)
    end

primitive _TagURL
  fun list_url(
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
      base_url + "/repos{/owner}{/repo}/tags")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

primitive TagJSONConverter is req.JSONConverter[Tag]
  """
  Converts a JSON object from the tags API into a `Tag`.

  Use trusted JSON when supplying credentials with a token. Calling
  `get_commit` on the returned `Tag` sends that token to `commit_url`.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Tag ? =>
    """
    Builds a `Tag` from its JSON representation.
    """
    let name = json("name").as_string()?
    let commit = json("commit")
    let commit_sha = commit("sha").as_string()?
    let commit_url = commit("url").as_string()?
    let zipball_url = json("zipball_url").as_string()?
    let tarball_url = json("tarball_url").as_string()?

    Tag(creds, name, commit_sha, commit_url, zipball_url, tarball_url)
