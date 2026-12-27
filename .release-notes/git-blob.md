## Read a Git blob by SHA

You can now read the exact version of a file you found in a directory listing even if the branch moves. Pass the blob SHA to `GetGitBlob` or `Repository.get_git_blob`.

```pony
GetGitBlob("ponylang", "ponyc", blob_sha, creds)
repo.get_git_blob(blob_sha)
```

Both calls return a promise for a `GitBlob` or a `RequestError`. Check `encoding` before decoding `content`. The 10 MiB response limit includes the Base64 and JSON overhead.
