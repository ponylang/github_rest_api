## List check suites for a commit

You can now list the check suites for a commit, branch or tag with `GetCommitCheckSuites(owner, repo, git_ref, creds)`. If you have a `Commit` or `CommitSummary`, call `get_check_suites()` on it. Pass a `CheckSuite` ID to `GetCheckSuiteRuns` to inspect the runs in that suite.

Use `app_id` to select a GitHub App. GitHub can return no suites for `check_name` even when a run has that name. Use `GetCommitCheckRuns` to find runs by name.
