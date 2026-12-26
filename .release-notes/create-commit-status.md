## Post commit statuses

Use `CreateCommitStatus` or `Repository.create_commit_status` to report a CI result. For example, call `repo.create_commit_status(sha, StatePending, "ci/build")` when a build starts. Wait for that request to succeed so a late pending report cannot replace the result. Use the same SHA and context with `StateSuccess`, `StateFailure` or `StateError` when the build finishes.

GitHub creates a new report each time it accepts a request. Check the history with `GetCommitStatuses` before retrying a failed request. GitHub can accept the report even if the response never reaches you.
