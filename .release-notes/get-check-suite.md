## Get a check suite by ID

You can now refresh one check suite with `GetCheckSuite(owner, repo, check_suite_id, creds)` or `repository.get_check_suite(check_suite_id)`. Use the ID from `CheckSuite.id` or `CheckRun.check_suite_id`. The latter can be `None`.

Read `status` and `conclusion` on the returned `CheckSuite`. Pass its ID to `GetCheckSuiteRuns` to inspect the individual runs.
