## List and fetch versions of an organization package

Use `GetOrganizationPackageVersions` to list active versions of a package. If you already have an `OrganizationPackage`, call `pkg.get_versions()`. To list deleted versions, call `pkg.get_versions(where state = DeletedPackageVersion)`.

Each `PackageVersion` has an ID, name and creation date. Pass the ID to `GetOrganizationPackageVersion` or `pkg.get_version(id)` to fetch one version. For container images, `container_tags` gives you the tags. An empty array means the image has no tags. `None` means GitHub supplied no container data.
