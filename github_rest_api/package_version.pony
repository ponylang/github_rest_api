use "json"
use "promises"
use req = "request"

type PackageVersionState is (ActivePackageVersion | DeletedPackageVersion)
  """
  The state of the package versions to list.
  """

primitive ActivePackageVersion
  """
  Selects active versions. GitHub uses this state by default.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this state.
    """
    "active"

primitive DeletedPackageVersion
  """
  Selects deleted versions.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this state.
    """
    "deleted"

type PackageVersionOrError is (PackageVersion | req.RequestError)
  """
  The result of fetching one package version.
  """

class val PackageVersion
  """
  A version of a package on GitHub Packages. Use the numeric ID to
  fetch the version again. The name can be a container image digest.

  An empty `container_tags` array means the image has no tags. `None` means
  GitHub supplied no container metadata. The model omits other metadata.
  """
  let id: I64
  let name: String
  let url: String
  let package_html_url: String
  let created_at: String
  let updated_at: String
  let html_url: (String | None)
  let deleted_at: (String | None)
  let container_tags: (Array[String] val | None)

  new val create(
    id': I64,
    name': String,
    url': String,
    package_html_url': String,
    created_at': String,
    updated_at': String,
    html_url': (String | None),
    deleted_at': (String | None),
    container_tags': (Array[String] val | None))
  =>
    """
    Pass `None` when GitHub supplies no container metadata. Pass an empty
    array for an image with no tags.
    """
    id = id'
    name = name'
    url = url'
    package_html_url = package_html_url'
    created_at = created_at'
    updated_at = updated_at'
    html_url = html_url'
    deleted_at = deleted_at'
    container_tags = container_tags'

primitive PackageVersionJSONConverter is req.JSONConverter[PackageVersion]
  """
  Converts a package version from GitHub Packages.
  """
  fun apply(json: JSONNav, creds: req.Credentials): PackageVersion ? =>
    """
    Accepts missing or null optional fields. A container object must
    include an array of string tags.
    """
    PackageVersion(
      json("id").as_i64()?,
      json("name").as_string()?,
      json("url").as_string()?,
      json("package_html_url").as_string()?,
      json("created_at").as_string()?,
      json("updated_at").as_string()?,
      _optional_string(json("html_url"))?,
      _optional_string(json("deleted_at"))?,
      _tags(json("metadata"))?)

  fun _optional_string(nav: JSONNav): (String | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_string()? end

  fun _tags(metadata: JSONNav): (Array[String] val | None) ? =>
    if _JSONAbsentOrNull(metadata) then return None end
    metadata.as_object()?
    let container = metadata("container")
    if _JSONAbsentOrNull(container) then return None end
    let tags = recover trn Array[String] end
    for value in container("tags").as_array()?.values() do
      tags.push(value as String)
    end
    consume tags

primitive GetOrganizationPackageVersions
  """
  Lists versions of a package that an organization owns. Use a classic
  personal access token with the `read:packages` scope.
  """
  fun apply(
    org: String,
    package_type: PackageType,
    package_name: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    state: (PackageVersionState | None) = None)
    : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
  =>
    """
    Pass the raw package name, including any slash. An empty string,
    `.` or `..` for `org` or `package_name` causes `InvalidURL`.

    GitHub lists active versions by default, with 30 versions per page.
    Use `MakePerPage` to set the page size. Use `next_page` on the result
    to fetch more versions.
    """
    _apply_at(
      "https://api.github.com",
      org,
      package_type,
      package_name,
      creds,
      per_page,
      state)

  fun _apply_at(
    base_url: String,
    org: String,
    package_type: PackageType,
    package_name: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    state: (PackageVersionState | None) = None)
    : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
  =>
    _get(
      _OrganizationPackageURL(base_url, org, (package_type, package_name)),
      creds,
      per_page,
      state)

  fun _get(
    package_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None),
    state: (PackageVersionState | None))
    : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
  =>
    match \exhaustive\ _PackageVersionsURL(package_url)
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      match state
      | let s: PackageVersionState => params.push(("state", s.query_value()))
      end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      _GetPaginatedList[PackageVersion](
        url + req.QueryParams(consume params),
        PackageVersionJSONConverter,
        creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[PackageVersion] | req.RequestError)] .> apply(e)
    end

primitive GetOrganizationPackageVersion
  """
  Fetches one version of a package that an organization owns. Use a
  classic personal access token with the `read:packages` scope.
  """
  fun apply(
    org: String,
    package_type: PackageType,
    package_name: String,
    version_id: I64,
    creds: req.Credentials)
    : Promise[PackageVersionOrError]
  =>
    """
    Pass the raw package name, including any slash, and the version ID.
    An empty string, `.` or `..` for `org` or `package_name`
    causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      org,
      package_type,
      package_name,
      version_id,
      creds)

  fun _apply_at(
    base_url: String,
    org: String,
    package_type: PackageType,
    package_name: String,
    version_id: I64,
    creds: req.Credentials)
    : Promise[PackageVersionOrError]
  =>
    _get(
      _OrganizationPackageURL(base_url, org, (package_type, package_name)),
      version_id,
      creds)

  fun _get(
    package_url: (String | req.InvalidURL),
    version_id: I64,
    creds: req.Credentials)
    : Promise[PackageVersionOrError]
  =>
    let p = Promise[PackageVersionOrError]
    match \exhaustive\ _PackageVersionsURL.single(package_url, version_id)
    | let url: String =>
      let r = req.ResultReceiver[PackageVersion](p, PackageVersionJSONConverter)
      req.JSONRequester.get(creds, url, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _PackageVersionsURL
  fun apply(package_url: (String | req.InvalidURL))
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ _CheckedPackageURL(package_url)
    | let url: String => url + "/versions"
    | let e: req.InvalidURL => e
    end

  fun single(package_url: (String | req.InvalidURL), version_id: I64)
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ apply(package_url)
    | let url: String => url + "/" + version_id.string()
    | let e: req.InvalidURL => e
    end
