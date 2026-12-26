use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type PackageType is
  ( ContainerPackage
  | DockerPackage
  | MavenPackage
  | NpmPackage
  | NuGetPackage
  | RubyGemsPackage )
  """
  The type of package to request from GitHub Packages.
  """

primitive ContainerPackage
  """
  Selects images pushed to the Container registry at `ghcr.io`.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "container"

primitive DockerPackage
  """
  Selects images pushed to the Docker registry at `docker.pkg.github.com`,
  including images that GitHub moved to the Container registry.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "docker"

primitive MavenPackage
  """
  Selects packages from the Maven and Gradle registries.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "maven"

primitive NpmPackage
  """
  Selects the npm registry.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "npm"

primitive NuGetPackage
  """
  Selects the NuGet registry.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "nuget"

primitive RubyGemsPackage
  """
  Selects the RubyGems registry.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "rubygems"

type PackageVisibility is
  (PublicPackage | PrivatePackage | InternalPackage)
  """
  The visibility filter that GitHub applies to the package list.
  """

primitive PublicPackage
  """
  Selects public packages.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "public"

primitive PrivatePackage
  """
  Selects private packages.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "private"

primitive InternalPackage
  """
  Selects internal packages in registries with granular permissions. In
  other registries, GitHub treats this filter as `PrivatePackage`.
  """
  fun query_value(): String =>
    """
    Returns the value GitHub accepts for this selection.
    """
    "internal"

type OrganizationPackageOrError is (OrganizationPackage | req.RequestError)
  """
  The result of fetching one package that an organization owns.
  """

class val OrganizationPackage
  """
  A package that an organization owns on GitHub Packages. The name can
  include a namespace and a slash. Pass it unchanged to
  `GetOrganizationPackage`.

  GitHub can omit `version_count` from list entries. Fetch the individual
  package for the count. A missing or null count gives `None`.

  If you construct a package or convert JSON yourself, use a trusted
  package API URL. The version and deletion methods send your token, if
  any, to the host in `url`. If the URL is wrong, you can delete a different
  resource.
  """
  let _creds: req.Credentials
  let id: I64
  let name: String
  let package_type: String
  let visibility: String
  let url: String
  let html_url: String
  let created_at: String
  let updated_at: String
  let version_count: (I64 | None)

  new val create(
    creds: req.Credentials,
    id': I64,
    name': String,
    package_type': String,
    visibility': String,
    url': String,
    html_url': String,
    created_at': String,
    updated_at': String,
    version_count': (I64 | None))
  =>
    """
    Stores the package metadata and credentials for later requests.
    Supply a trusted package API URL. Deletion uses this URL to select
    the target. Version and deletion requests send the token, if any,
    to this host. Pagination sends it to linked pages too.
    """
    _creds = creds
    id = id'
    name = name'
    package_type = package_type'
    visibility = visibility'
    url = url'
    html_url = html_url'
    created_at = created_at'
    updated_at = updated_at'
    version_count = version_count'

  fun get_versions(
    per_page: (PerPage | None) = None,
    state: (PackageVersionState | None) = None)
    : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
  =>
    """
    Lists versions of this package. GitHub returns active versions by
    default. Use `DeletedPackageVersion` to list deleted versions instead.
    A query or fragment in `url` causes `InvalidURL`.
    """
    GetOrganizationPackageVersions._get(url, _creds, per_page, state)

  fun get_version(version_id: I64): Promise[PackageVersionOrError] =>
    """
    Fetches one version of this package by ID. A query or fragment in
    `url` causes `InvalidURL`.
    """
    GetOrganizationPackageVersion._get(url, version_id, _creds)

  fun delete(): Promise[req.DeletedOrError] =>
    """
    Deletes the package at `url` and all its versions with the stored
    credentials. GitHub selects the current package by name. The request
    omits `id`. Before retrying, fetch the package again, compare its ID
    with the original ID and check for new versions.

    To delete only one version, use `delete_version`.
    Use `DeleteOrganizationPackage` to supply different credentials.
    A query or fragment in `url` causes `InvalidURL`.
    """
    _DeletePackageResource(_CheckedPackageURL(url), _creds)

  fun delete_version(version_id: I64): Promise[req.DeletedOrError] =>
    """
    Deletes one version of this package with the stored credentials.
    Use `DeleteOrganizationPackageVersion` to supply different
    credentials. A query or fragment in `url` causes `InvalidURL`.
    """
    _DeletePackageResource(_PackageVersionsURL.single(url, version_id), _creds)

primitive OrganizationPackageJSONConverter is
  req.JSONConverter[OrganizationPackage]
  """
  Converts a GitHub Packages entry for an organization.

  Use trusted JSON. The version and deletion methods send the token,
  if any, to the host in `url`. If the URL is wrong, you can delete a different
  resource. Follow pagination links only from a trusted source.
  """
  fun apply(json: JSONNav, creds: req.Credentials): OrganizationPackage ? =>
    """
    Accepts a missing, null or integer version count. Any other value
    raises an error.
    """
    let count = json("version_count")
    OrganizationPackage(
      creds,
      json("id").as_i64()?,
      json("name").as_string()?,
      json("package_type").as_string()?,
      json("visibility").as_string()?,
      json("url").as_string()?,
      json("html_url").as_string()?,
      json("created_at").as_string()?,
      json("updated_at").as_string()?,
      if _JSONAbsentOrNull(count) then None else count.as_i64()? end)

primitive GetOrganizationPackages
  """
  Lists packages of one type that an organization owns.
  Use a classic personal access token with the `read:packages` scope.
  Without a token, the request goes to GitHub without authentication.
  """
  fun apply(
    org: String,
    package_type: PackageType,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    visibility: (PackageVisibility | None) = None)
    : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
  =>
    """
    Omit `visibility` to include every package the caller can read in the
    selected package type. GitHub uses 30 results per page by default. Use
    `MakePerPage` to set a page size and `next_page` to fetch the next page.
    An empty string, `.` or `..` for `org` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com", org, package_type, creds, per_page, visibility)

  fun _apply_at(
    base_url: String,
    org: String,
    package_type: PackageType,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    visibility: (PackageVisibility | None) = None)
    : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
  =>
    match \exhaustive\ _OrganizationPackageURL(base_url, org)
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      params.push(("package_type", package_type.query_value()))
      match visibility
      | let v: PackageVisibility => params.push(("visibility", v.query_value()))
      end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      _GetPaginatedList[OrganizationPackage](
        url + req.QueryParams(consume params),
        OrganizationPackageJSONConverter,
        creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
        .> apply(e)
    end

primitive GetOrganizationPackage
  """
  Fetches one package by organization, package type and name. Use a classic
  personal access token with the `read:packages` scope. Without a token,
  the request goes to GitHub without authentication.
  """
  fun apply(
    org: String,
    package_type: PackageType,
    package_name: String,
    creds: req.Credentials)
    : Promise[OrganizationPackageOrError]
  =>
    """
    Pass the raw name, including any slash. The operation encodes it as one
    path segment. An empty string, `.` or `..` for `org` or `package_name`
    causes `InvalidURL`.
    """
    _apply_at("https://api.github.com", org, package_type, package_name, creds)

  fun _apply_at(
    base_url: String,
    org: String,
    package_type: PackageType,
    package_name: String,
    creds: req.Credentials)
    : Promise[OrganizationPackageOrError]
  =>
    let p = Promise[OrganizationPackageOrError]
    match \exhaustive\ _OrganizationPackageURL(
      base_url, org, (package_type, package_name))
    | let url: String =>
      let r =
        req.ResultReceiver[OrganizationPackage](
          p, OrganizationPackageJSONConverter)
      req.JSONRequester.get(creds, url, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _OrganizationPackageURL
  fun apply(
    base_url: String,
    org: String,
    target: ((PackageType, String) | None) = None)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Organization", org)
    | let e: req.InvalidURL => return e
    end
    let vars = ut.URITemplateVariables .> set("org", org)
    let suffix =
      match \exhaustive\ target
      | (let kind: PackageType, let name: String) =>
        match _ValidPathSegment.check("Package name", name)
        | let e: req.InvalidURL => return e
        end
        vars.set("package_type", kind.query_value())
        vars.set("package_name", name)
        "{/package_type}{/package_name}"
      | None => ""
      end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/orgs{/org}/packages" + suffix)
    | let tpl: ut.URITemplate => tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

primitive _CheckedPackageURL
  fun apply(package_url: (String | req.InvalidURL))
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ package_url
    | let url: String =>
      if url.contains("?") or url.contains("#") then
        req.InvalidURL("Expected a package URL without a query or fragment")
      else
        url
      end
    | let e: req.InvalidURL => e
    end
