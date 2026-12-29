## List check runs for a check suite

You can now list the checks in one suite with `GetCheckSuiteRuns(owner, repo, check_suite_id, creds)` or `repository.get_check_suite_runs(check_suite_id)`. If a `CheckRun` has a `check_suite_id`, use it to find other checks in the same suite.

Filter by name or status. GitHub returns the latest runs by default. Pass `where filter = AllCheckRuns` to include earlier runs. Use `next_page` to fetch more checks.
