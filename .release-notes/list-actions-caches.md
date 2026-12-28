## List GitHub Actions caches

You can now find the largest caches in a repository or check the last access time of each cache. Use `GetRepositoryActionsCaches` or `Repository.get_actions_caches`. For example, to list the largest caches on `main` first, use

```pony
GetRepositoryActionsCaches(
  "owner", "repo", creds
  where git_ref = "refs/heads/main", sort = SortBySizeInBytes)
```

Each `ActionsCache` includes its ID, full Git ref, key, version, size in bytes, creation time and last access time. Pass a key prefix with `key` to narrow the list. Use `next_page` to fetch more results.
