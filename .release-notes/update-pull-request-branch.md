## Update a pull request branch from its base

Use `UpdatePullRequestBranch` or `PullRequest.update_branch` to ask GitHub to merge the latest base branch changes into the pull request branch.

```pony
pr.update_branch(reviewed_sha)
```

Pass the head SHA you reviewed to reject a changed head. If you omit it, GitHub uses the current head. A `PullRequestBranchUpdate` means GitHub accepted the request. Check the branch to see whether the update finished.
