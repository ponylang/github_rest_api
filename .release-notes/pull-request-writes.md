## Open and update pull requests

You can now open a pull request with `CreatePullRequest` or `Repository.create_pull_request()`. This example opens a draft from `fix` into `main`.

```pony
repo.create_pull_request("Fix the build", "fix", "main" where draft = true)
```

Use `UpdatePullRequest` or `PullRequest.update()` to change the title, body, target branch, or maintainer permissions. You can also close or reopen a pull request. Omit fields you want to leave unchanged.

```pony
pr.update(where new_state = StateClosed)
```
