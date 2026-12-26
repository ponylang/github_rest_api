## Merge pull requests

You can now merge a pull request with `MergePullRequest` or `PullRequest.merge`. Pass the head SHA you reviewed to require that the head still matches. GitHub returns HTTP 409 if the head differs. The base branch can still change. If you omit the SHA, GitHub can merge the latest head.

These calls show two ways to request the same squash merge. Use one of them.

```pony
MergePullRequest(owner, repo, number, creds, sha, SquashMerge)
pr.merge(sha, SquashMerge)
```

You can also select `MergeCommit` or `RebaseMerge`. A `PullRequestMergeResult` gives you the outcome, commit SHA and GitHub's message. This endpoint cannot merge stacked pull requests or use a merge queue.

For callers of the `request` package, `JSONRequester.put` sends a PUT request with a body and expects a JSON response with HTTP 200.
