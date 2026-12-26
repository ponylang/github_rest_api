## Find packages that an organization owns

You can now list an organization's GitHub packages by type with `GetOrganizationPackages`. For example, to list public container packages, call

```pony
GetOrganizationPackages(
  "ponylang", ContainerPackage, creds where visibility = PublicPackage)
```

Use `next_page()` on the result page to fetch more packages. To fetch a single package, pass its name to `GetOrganizationPackage`. Include any namespace and slash in the name. The library encodes the slash for you.

GitHub can omit the version count from list entries. `OrganizationPackage.version_count` is `None` when GitHub omits the count or sends a null value. Fetch the individual package to check its count.
