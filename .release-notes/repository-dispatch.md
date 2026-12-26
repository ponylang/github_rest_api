## Send a repository dispatch event

Use `CreateRepositoryDispatch` or `repo.create_dispatch` to notify workflows and webhooks that listen for `repository_dispatch`. For example, after you publish a package, send its version to a repository that uses it.

```pony
repo.create_dispatch("package-published", [("version", "1.2.3")])
```

The promise returns `Deleted` when GitHub accepts the event with a 204 response. It can also return a `RequestError`. Check for delivery before retrying. One event can start multiple workflows, and GitHub returns no run ID.
