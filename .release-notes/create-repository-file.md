## Create a repository file

You can now create a file in one commit. Pass a new path, a commit message and the raw bytes. `CreateRepositoryFile` encodes the bytes as Base64.

```pony
CreateRepositoryFile(
  "owner", "repo", "VERSION", "Set the initial version",
  "1.0.0\n".array(), creds, "release")
```

If you already have a `Repository`, call `repo.create_file(path, message, data, branch)`. Both forms use the default branch if you omit `branch`. On success, `RepositoryFileUpdate` gives you the path, blob SHA and commit SHA. Use `UpdateRepositoryFile` with the current blob SHA to replace an existing file.

Code that receives a `Repository` can now use the stored credentials to create files. Use read-only credentials when you share a repository for inspection.

For requests that return JSON, `JSONRequester.put_created` expects HTTP 201. The existing `put` and `put_accepted` constructors still expect 200 and 202 respectively.
