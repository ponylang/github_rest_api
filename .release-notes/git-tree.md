## List paths in a Git tree

You can now list paths by tree SHA or reference name with `GetGitTree` or `Repository.get_git_tree`. By default you get one directory level. Pass `true` to include descendants.

```pony
GetGitTree("ponylang", "ponyc", "main", creds, true)
repo.get_git_tree("main", true)
```

Both calls return a promise for a `GitTree` or a `RequestError`. Check `truncated` before you use the listing. If GitHub cuts it short, fetch one level at a time with the SHA of each directory entry.
