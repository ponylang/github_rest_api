use "json"
use "promises"
use req = "request"

primitive SortByCreatedAt
  """
  Sort Actions caches by creation time.
  """
  fun query_value(): String val =>
    """
    Return the GitHub sort parameter for creation time.
    """
    "created_at"

primitive SortByLastAccessedAt
  """
  Sort Actions caches by last access time.
  """
  fun query_value(): String val =>
    """
    Return the GitHub sort parameter for last access time.
    """
    "last_accessed_at"

primitive SortBySizeInBytes
  """
  Sort Actions caches by size in bytes.
  """
  fun query_value(): String val =>
    """
    Return the GitHub sort parameter for size in bytes.
    """
    "size_in_bytes"

type ActionsCacheSort is
  (SortByCreatedAt | SortByLastAccessedAt | SortBySizeInBytes)
  """
  Choose how GitHub orders a list of Actions caches.
  """

class val ActionsCache
  """
  Metadata for one GitHub Actions cache. `reference` holds the full Git
  ref. Caches with the same key can have different refs or versions.
  GitHub supplies the timestamps as strings.
  """
  let id: I64
  let reference: String
  let key: String
  let version: String
  let created_at: String
  let last_accessed_at: String
  let size_in_bytes: I64

  new val create(
    id': I64,
    reference': String,
    key': String,
    version': String,
    created_at': String,
    last_accessed_at': String,
    size_in_bytes': I64)
  =>
    """
    Record the cache metadata from GitHub.
    """
    id = id'
    reference = reference'
    key = key'
    version = version'
    created_at = created_at'
    last_accessed_at = last_accessed_at'
    size_in_bytes = size_in_bytes'

primitive ActionsCacheJSONConverter is req.JSONConverter[ActionsCache]
  """
  Convert one entry from the `actions_caches` array.
  """
  fun apply(json: JSONNav, creds: req.Credentials): ActionsCache ? =>
    """
    Require integer IDs and sizes and strings for the other fields.
    """
    ActionsCache(
      json("id").as_i64()?,
      json("ref").as_string()?,
      json("key").as_string()?,
      json("version").as_string()?,
      json("created_at").as_string()?,
      json("last_accessed_at").as_string()?,
      json("size_in_bytes").as_i64()?)

primitive GetRepositoryActionsCaches
  """
  List GitHub Actions caches in a repository. Public repositories need
  no token. For private repositories use a fine-grained token with Actions
  read access or a classic token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    git_ref: String = "",
    key: String = "",
    sort: (ActionsCacheSort | None) = None,
    direction: (SortDirection | None) = None)
    : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
  =>
    """
    Pass a full Git ref such as `refs/heads/main` or `refs/pull/42/merge`
    and a cache key or key prefix. Empty strings omit those filters.
    GitHub lists the most recently accessed caches first by default.
    Use `MakePerPage` to set the page size and `next_page` for more
    results. The page omits the total count.

    An empty string, `.` or `..` for `owner` or `repo` gives `InvalidURL`.
    If any entry has a missing, null or mistyped field, the whole page
    gives `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      per_page,
      git_ref,
      key,
      sort,
      direction)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    git_ref: String = "",
    key: String = "",
    sort: (ActionsCacheSort | None) = None,
    direction: (SortDirection | None) = None)
    : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
  =>
    _get(
      _RepositoryURL(base_url, owner, repo),
      creds,
      per_page,
      git_ref,
      key,
      sort,
      direction)

  fun _get(
    repository: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None),
    git_ref: String,
    key: String,
    sort: (ActionsCacheSort | None),
    direction: (SortDirection | None))
    : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
  =>
    match \exhaustive\ repository
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      if git_ref != "" then params.push(("ref", git_ref)) end
      if key != "" then params.push(("key", key)) end
      match sort
      | let s: ActionsCacheSort => params.push(("sort", s.query_value()))
      end
      match direction
      | let d: SortDirection => params.push(("direction", d.query_value()))
      end
      let target: String =
        url + "/actions/caches" + req.QueryParams(consume params)
      _NamedArrayPage[ActionsCache]("actions_caches", ActionsCacheJSONConverter)
        .fetch(target, creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[ActionsCache] | req.RequestError)] .> apply(e)
    end
