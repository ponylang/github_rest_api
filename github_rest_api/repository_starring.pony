use "promises"
use req = "request"
use ut = "uri/template"

primitive StarRepository
  """
  Stars a GitHub repository for the authenticated user.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Stars the repository identified by `owner` and `repo` for the
    authenticated user. The returned promise resolves to `Deleted` on HTTP
    204. Passing `""`, `"."`, or `".."` for `owner` or `repo` fails with
    `InvalidURL` without sending a request.
    """
    _apply_at("https://api.github.com", owner, repo, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    match \exhaustive\ _StarredRepositoryURL(base_url, owner, repo)
    | let u: String =>
      let p = Promise[req.DeletedOrError]
      req.NoContentRequester.put(creds, u, req.DeletedResultReceiver(p))
      p
    | let e: req.InvalidURL =>
      Promise[req.DeletedOrError] .> apply(e)
    end

primitive UnstarRepository
  """
  Unstars a GitHub repository for the authenticated user.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Unstars the repository identified by `owner` and `repo` for the
    authenticated user. The returned promise resolves to `Deleted` on HTTP
    204. Passing `""`, `"."`, or `".."` for `owner` or `repo` fails with
    `InvalidURL` without sending a request.
    """
    _apply_at("https://api.github.com", owner, repo, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    match \exhaustive\ _StarredRepositoryURL(base_url, owner, repo)
    | let u: String =>
      let p = Promise[req.DeletedOrError]
      req.NoContentRequester.delete(creds, u, req.DeletedResultReceiver(p))
      p
    | let e: req.InvalidURL =>
      Promise[req.DeletedOrError] .> apply(e)
    end

primitive CheckRepositoryStar
  """
  Checks whether a GitHub repository is starred by the authenticated user.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    """
    Checks whether the repository identified by `owner` and `repo` is starred
    by the authenticated user. The returned promise resolves to `true` on HTTP
    204 and `false` on HTTP 404. GitHub also returns 404 when the repository
    does not exist or is inaccessible to your credentials. Passing `""`, `"."`,
    or `".."` for `owner` or `repo` fails with `InvalidURL` without sending a
    request.
    """
    _apply_at("https://api.github.com", owner, repo, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    match \exhaustive\ _StarredRepositoryURL(base_url, owner, repo)
    | let u: String =>
      let p = Promise[req.BoolOrError]
      req.CheckRequester(creds, u, req.BoolResultReceiver(p))
      p
    | let e: req.InvalidURL =>
      Promise[req.BoolOrError] .> apply(e)
    end

primitive GetAuthenticatedUserStarredRepositories
  """
  Lists repositories starred by the authenticated user as a paginated list.
  """
  fun apply(
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories starred by the authenticated user. Use `MakePerPage` to
    set the page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. If any repository on the page is
    empty (with a null `pushed_at`), fetching that page fails with
    `ConversionFailed`.
    """
    _apply_at("https://api.github.com", creds, per_page)

  fun _apply_at(
    base_url: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    _GetPaginatedRepositories(base_url + "/user/starred", creds, per_page)

primitive GetUserStarredRepositories
  """
  Lists repositories starred by a GitHub user as a paginated list.
  """
  fun apply(
    username: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories starred by `username`. Use `MakePerPage` to set the
    page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. Passing `""`, `"."`, or `".."` for
    `username` fails with `InvalidURL` without sending a request. If any
    repository on the page is empty (with a null `pushed_at`), fetching that
    page fails with `ConversionFailed`.
    """
    _apply_at("https://api.github.com", username, creds, per_page)

  fun _apply_at(
    base_url: String,
    username: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    match \exhaustive\ _UserStarredRepositoriesURL(base_url, username)
    | let u: String =>
      _GetPaginatedRepositories(u, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Repository] | req.RequestError)] .> apply(e)
    end

primitive _UserStarredRepositoriesURL
  fun apply(
    base_url: String,
    username: String)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Username", username)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/users{/username}/starred")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables .> set("username", username)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError =>
      req.InvalidURL(e.message)
    end

primitive _StarredRepositoryURL
  fun apply(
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
      base_url + "/user/starred{/owner}{/repo}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError =>
      req.InvalidURL(e.message)
    end
