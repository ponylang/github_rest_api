## Delete a repository file

You can now delete a file in one commit. Read the file on the target branch with `GetRepositoryContent`. Pass its current blob SHA from `RepositoryFile.sha`.

```pony
DeleteRepositoryFile(
  "owner", "repo", "old.txt", file.sha, "Remove the old list",
  creds, "cleanup")
```

If you already have a `Repository`, call `repo.delete_file(path, sha, message, branch)`. Both forms use the default branch if you omit `branch`. On success, `RepositoryFileDeletion.commit_sha` identifies the commit that deleted the file.

Code that receives a `Repository` can now use the stored credentials to delete files. Use read-only credentials when you share a repository for inspection.
