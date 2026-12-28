## Update a repository file

You can now replace an existing file in one commit. Read the file on the target branch with `GetRepositoryContent`. Pass the current blob SHA from `RepositoryFile.sha` and the complete new file as raw bytes. `UpdateRepositoryFile` encodes the bytes as Base64.

```pony
UpdateRepositoryFile(
  "owner", "repo", "VERSION", file.sha, "Bump the version",
  "1.2.3\n".array(), creds, "release")
```

If you already have a `Repository`, call `repo.update_file(path, sha, message, data, branch)`. Both forms use the default branch if you omit `branch`. On success, `RepositoryFileUpdate` gives you the path, new blob SHA and commit SHA.

Code that receives a `Repository` can now use the stored credentials to update files. Use read-only credentials when you share a repository for inspection.
