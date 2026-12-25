## Check pull request merge status and list commit pull requests

You can now check whether a pull request has been merged with `CheckPullRequestMerged` or `PullRequest.is_merged()`. Both return a promise that resolves to `true` on HTTP 204 and `false` on HTTP 404.

```pony
CheckPullRequestMerged(owner, repo, 272, creds)
pull_request.is_merged()
```

You can also list pull requests associated with a commit as a paginated list with `GetCommitPullRequests` or `Commit.get_pull_requests()`. Both accept an optional `PerPage` page size.

```pony
GetCommitPullRequests(owner, repo, sha, creds)
commit.get_pull_requests()
```
