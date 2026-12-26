use "promises"
use req = "request"

primitive DeleteOrganizationPackage
  """
  Deletes a package that an organization owns, including all versions.
  Use `DeleteOrganizationPackageVersion` to delete only one version.

  You need admin access to the organization. For registries with granular
  permissions, you also need admin access to the package. A classic personal
  access token needs the `read:packages` and `delete:packages` scopes.
  GitHub refuses to delete a public package if any version has more than
  5,000 downloads.
  """
  fun apply(
    org: String,
    package_type: PackageType,
    package_name: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass the raw name, including any slash. An empty string, `.` or `..`
    for `org` or `package_name` causes `InvalidURL`. GitHub selects
    the current package by name. Before retrying a failed request,
    fetch the package again, compare its ID with the original ID and
    check for new versions. GitHub can accept changes between the check
    and the deletion.
    """
    _apply_at("https://api.github.com", org, package_type, package_name, creds)

  fun _apply_at(
    base_url: String,
    org: String,
    package_type: PackageType,
    package_name: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let url =
      _OrganizationPackageURL(base_url, org, (package_type, package_name))
    _DeletePackageResource(_CheckedPackageURL(url), creds)

primitive DeleteOrganizationPackageVersion
  """
  Deletes one version of a package that an organization owns.

  You need admin access to the organization. For registries with granular
  permissions, you also need admin access to the package. A classic personal
  access token needs the `read:packages` and `delete:packages` scopes.
  GitHub refuses to delete a public version with more than 5,000 downloads.
  """
  fun apply(
    org: String,
    package_type: PackageType,
    package_name: String,
    version_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass the raw package name and the numeric version ID. An empty string,
    `.` or `..` for `org` or `package_name` causes `InvalidURL`. Check
    whether the version still exists before retrying a failed request.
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
    : Promise[req.DeletedOrError]
  =>
    let url =
      _OrganizationPackageURL(base_url, org, (package_type, package_name))
    _DeletePackageResource(_PackageVersionsURL.single(url, version_id), creds)

primitive _DeletePackageResource
  fun apply(url: (String | req.InvalidURL), creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    match \exhaustive\ url
    | let target: String =>
      req.NoContentRequester.delete(creds, target, req.DeletedResultReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p
