## Remove Repository.has_downloads for GitHub REST API 2026-03-10

GitHub removed the `has_downloads` field from repository responses in REST API version `2026-03-10`. Because every request now sends `X-GitHub-Api-Version: 2026-03-10`, we removed `has_downloads` from `Repository` and `has_downloads'` from `Repository.create`.

Remove any reads of `Repository.has_downloads`. If you call `Repository.create` directly, remove the `has_downloads'` argument.

Before:

```pony
env.out.print("Issues: " + repo.has_issues.string())
env.out.print("Downloads: " + repo.has_downloads.string())
env.out.print("Wiki: " + repo.has_wiki.string())
```

After:

```pony
env.out.print("Issues: " + repo.has_issues.string())
env.out.print("Wiki: " + repo.has_wiki.string())
```

Before (`Repository.create` call):

```pony
disabled' = false,
has_downloads' = true,
has_issues' = true,
```

After (`Repository.create` call):

```pony
disabled' = false,
has_issues' = true,
```
