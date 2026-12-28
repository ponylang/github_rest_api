## Delete a GitHub Actions cache

Several caches can share a key. You can now remove one of them by ID. List the caches with `GetRepositoryActionsCaches` and check the key, Git ref and version of the entry you want to remove.

```pony
DeleteActionsCache("owner", "repo", cache.id, creds)
```

If you already have a `Repository`, call `repo.delete_actions_cache(cache.id)`. Both calls return a promise that resolves to `Deleted` on success or a request error on failure. If the outcome is uncertain, list the caches again before you retry.

Code that receives a `Repository` can now use the stored credentials to delete caches. Use read-only credentials when you share a repository for inspection.
