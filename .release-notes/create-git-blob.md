## Create a Git blob

You can now store file contents without creating a commit or changing a branch. Pass raw bytes to `CreateGitBlob(owner, repo, data, creds)` or `repository.create_git_blob(data)`. Both calls encode the bytes as Base64.

On success, the promise resolves to a `GitBlobSummary` with the blob SHA and API URL. Use a token with write access to Contents. Repository readers may see the contents even if you never commit the blob.
