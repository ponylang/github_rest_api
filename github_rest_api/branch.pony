use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type BranchOrError is (Branch | req.RequestError)
  """
  The result of an operation that fetches a single `Branch`.
  """

class val Branch
  """
  A GitHub repository branch, holding its name, tip commit SHA and API URL,
  and whether branch protection is enabled. Call `get_commit` to fetch the
  full `Commit` at `commit_url`.

  If you construct a branch or convert JSON yourself, use a trusted
  `commit_url`. If your credentials include a token, `get_commit` sends that
  token to `commit_url`.
  """
  let _creds: req.Credentials
  let name: String
  let commit_sha: String
  let commit_url: String
  let protected: Bool

  new val create(
    creds: req.Credentials,
    name': String,
    commit_sha': String,
    commit_url': String,
    protected': Bool)
  =>
    """
    Creates a `Branch`. Pass a trusted `commit_url'`; if `creds` includes a
    token, `get_commit` sends that token to `commit_url'`.
    """
    _creds = creds
    name = name'
    commit_sha = commit_sha'
    commit_url = commit_url'
    protected = protected'

  fun get_commit(): Promise[CommitOrError] =>
    """
    Fetches the full `Commit` at this branch's `commit_url`.
    """
    GetCommit.by_url(commit_url, _creds)

primitive GetRepositoryBranches
  """
  Lists branches in a repository as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Branch] | req.RequestError)]
  =>
    """
    Lists branches in `owner`/`repo` as a paginated list. When `per_page` is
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
    : Promise[(PaginatedList[Branch] | req.RequestError)]
  =>
    match \exhaustive\ _BranchURL.list_url(base_url, owner, repo)
    | let u: String =>
      _GetPaginatedList[Branch](u, BranchJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Branch] | req.RequestError)] .> apply(e)
    end

primitive GetBranch
  """
  Fetches a single branch in a repository by name.
  """
  fun apply(
    owner: String,
    repo: String,
    branch: String,
    creds: req.Credentials)
    : Promise[BranchOrError]
  =>
    """
    Fetches branch `branch` in `owner`/`repo`. Branch names containing `/`
    (such as `"release/1.x"`) are percent-encoded automatically. Passing
    `""`, `"."`, or `".."` for `owner`, `repo`, or `branch` resolves the
    returned promise to `InvalidURL` without opening a connection.
    """
    _apply_at("https://api.github.com", owner, repo, branch, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    branch: String,
    creds: req.Credentials)
    : Promise[BranchOrError]
  =>
    match \exhaustive\ _BranchURL(base_url, owner, repo, branch)
    | let u: String => _by_url(u, creds)
    | let e: req.InvalidURL => Promise[BranchOrError] .> apply(e)
    end

  fun _by_url(url: String, creds: req.Credentials): Promise[BranchOrError] =>
    let p = Promise[BranchOrError]
    let r = req.ResultReceiver[Branch](p, BranchJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

primitive _BranchURL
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
      base_url + "/repos{/owner}{/repo}/branches")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun apply(
    base_url: String,
    owner: String,
    repo: String,
    branch: String)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Branch", branch)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/branches{/branch}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("branch", branch)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun expand_template(branches_url: String, branch: String)
    : (String | req.InvalidURL)
  =>
    _ExpandTemplateSegment(
      branches_url,
      "branch",
      "Branch",
      branch,
      "Repository branches_url template does not accept a branch")

primitive BranchJSONConverter is req.JSONConverter[Branch]
  """
  Converts a JSON object from the branches API into a `Branch`.

  Use trusted JSON when supplying credentials with a token. Calling
  `get_commit` on the returned `Branch` sends that token to `commit_url`.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Branch ? =>
    """
    Builds a `Branch` from its JSON representation.
    """
    let name = json("name").as_string()?
    let commit = json("commit")
    let commit_sha = commit("sha").as_string()?
    let commit_url = commit("url").as_string()?
    let protected = json("protected").as_bool()?

    Branch(creds, name, commit_sha, commit_url, protected)
