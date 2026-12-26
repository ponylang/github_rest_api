## Compare commits

You can now compare two branches, tags, or commit SHAs. The result tells you how far the head is ahead of or behind the base. It also lists the commits that the head adds and up to 300 changed files.

Use either call to compare the same two revisions of `ponylang/github_rest_api`.

```pony
CompareCommits(
  "ponylang",
  "github_rest_api"
  where base = "cc7b172",
  head = "239a472",
  creds = creds)
repo.compare_commits(where base = "cc7b172", head = "239a472")
```

On success, read `comparison.commits.results` for the first page and call `comparison.commits.next_page()` for the next one. Keep `comparison.files` for the whole comparison. GitHub sends the files only on the first page.
