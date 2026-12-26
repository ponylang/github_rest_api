## List and fetch check runs

Use `GetCommitCheckRuns` to list checks for a commit, branch or tag. If you have a `Commit` or `CommitSummary`, call `commit.get_check_runs()`. For example, to include earlier completed checks, call

```pony
commit.get_check_runs(where status = CompletedChecks, filter = AllCheckRuns)
```

A completed check can fail. Read its `conclusion` to see the result. Use `GetCheckRun` or `repo.get_check_run(check.id)` to fetch a check again. GitHub tracks commit statuses separately from check runs.
