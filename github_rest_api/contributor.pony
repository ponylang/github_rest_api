use "json"
use "promises"
use req = "request"

class val Contributor
  """
  A contributor and the number of commits GitHub credits to them.
  `contributor_type` holds the `type` field, such as `"User"` or
  `"Anonymous"`. GitHub can return an author name and email address
  for an anonymous entry. Take care when you share this information.

  For `id`, `login`, `html_url`, `name` and `email`, `None` means GitHub
  omitted the field or returned null.
  """
  let contributions: I64
  let contributor_type: String
  let id: (I64 | None)
  let login: (String | None)
  let html_url: (String | None)
  let name: (String | None)
  let email: (String | None)

  new val create(
    contributions': I64,
    contributor_type': String,
    id': (I64 | None) = None,
    login': (String | None) = None,
    html_url': (String | None) = None,
    name': (String | None) = None,
    email': (String | None) = None)
  =>
    """
    Create a contributor with optional account and author details.
    """
    contributions = contributions'
    contributor_type = contributor_type'
    id = id'
    login = login'
    html_url = html_url'
    name = name'
    email = email'

primitive ContributorJSONConverter is req.JSONConverter[Contributor]
  """
  Convert an account or anonymous entry from the contributor list.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Contributor ? =>
    """
    Require an integer `contributions` and a string `type`. Reject
    incorrect types for any non-null optional fields that `Contributor` uses.
    """
    let id = json("id")
    Contributor(
      json("contributions").as_i64()?,
      json("type").as_string()?,
      if not _JSONAbsentOrNull(id) then id.as_i64()? end,
      _string(json("login"))?,
      _string(json("html_url"))?,
      _string(json("name"))?,
      _string(json("email"))?)

  fun _string(nav: JSONNav): (String | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_string()? end

primitive GetRepositoryContributors
  """
  List contributors in descending order of commit count. GitHub can
  return data that is a few hours old. It groups commits by account and
  links only the first 500 author email addresses to accounts. Other
  authors can appear as anonymous contributors.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    include_anonymous: Bool = false,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Contributor] | req.RequestError)]
  =>
    """
    Set `include_anonymous` to include entries without a GitHub account
    link. These entries can include author email addresses. GitHub returns
    30 entries per page by default. Use `MakePerPage` to change this.
    A 204 response gives an empty page without links. Use this operation
    directly if a null `pushed_at` prevents conversion to `Repository`.

    Public repositories need no token. A fine-grained token needs read
    access to Metadata. Page navigation sends any token to the targets
    in GitHub's `Link` header. An empty string, `.` or `..` for `owner` or
    `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com", owner, repo, creds, include_anonymous, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    include_anonymous: Bool = false,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Contributor] | req.RequestError)]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let base: String =>
      _list(base + "/contributors", creds, include_anonymous, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Contributor] | req.RequestError)] .> apply(e)
    end

  fun _list(
    url: String,
    creds: req.Credentials,
    include_anonymous: Bool,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Contributor] | req.RequestError)]
  =>
    let p = Promise[(PaginatedList[Contributor] | req.RequestError)]
    if url.contains("?") or url.contains("#") then
      let msg = "Expected a contributors URL without a query or fragment"
      return p .> apply(req.InvalidURL(msg))
    end
    let params = recover trn Array[(String, String)] end
    if include_anonymous then params.push(("anon", "1")) end
    match per_page
    | let n: PerPage => params.push(("per_page", n().string()))
    end
    let page =
      PaginatedListJSONConverter[Contributor]._with_empty_page(
        ContributorJSONConverter, creds)
    let receiver = PaginatedResultReceiver[Contributor](p, page)
    let target: String val = url + req.QueryParams(consume params)
    req.LinkedJSONRequester(creds, target, receiver)
    p
