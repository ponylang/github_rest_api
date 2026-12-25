## List and inspect repository branches and tags

You can now list repository branches with `GetRepositoryBranches` or `Repository.get_branches()`, and fetch a single branch by name with `GetBranch` or `Repository.get_branch()`. Each returned `Branch` exposes its `name`, `commit_sha`, `commit_url`, and `protected` flag, and provides `get_commit()` to fetch the full `Commit`.

```pony
GetRepositoryBranches(owner, repo, creds)
repository.get_branches()

GetBranch(owner, repo, "main", creds)
repository.get_branch("main")
branch.get_commit()
```

You can also list repository tags with `GetRepositoryTags` or `Repository.get_tags()`. Each returned `Tag` exposes its `name`, `commit_sha`, `commit_url`, `zipball_url`, and `tarball_url`, and provides `get_commit()` to fetch the full `Commit`. Both branch listing and tag listing accept an optional `PerPage` page size.

```pony
GetRepositoryTags(owner, repo, creds)
repository.get_tags()
repo_tag.get_commit()
```
