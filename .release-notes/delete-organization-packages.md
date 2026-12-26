## Delete an organization package or one version

Use `DeleteOrganizationPackageVersion` to remove one version of a package. Pass the organization, package type, raw package name, version ID and credentials. For example, to remove one version of a container image, call

```pony
DeleteOrganizationPackageVersion(org, ContainerPackage, name, id, write_creds)
```

To delete the package and **all its versions**, use `DeleteOrganizationPackage`.

If you have an `OrganizationPackage`, call `pkg.delete_version(id)` or `pkg.delete()`. These methods use the credentials stored in the package. Use the operation primitives if you need a different token for deletion.
