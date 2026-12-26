## Read commit status history and combined status

Use `GetCommitStatuses` to list reports from CI services, newest first. Use `GetCombinedCommitStatus` for GitHub's overall state and the latest status in each context. If you have a `Commit` or `CommitSummary`, call `commit.get_statuses()` or `commit.get_combined_status()`.

The combined state covers all contexts, even when the first page holds only some of them. GitHub reports `pending` when no service has posted a status. A commit with successful check runs can still have no statuses. Use `GetCommitCheckRuns` to read those checks.
