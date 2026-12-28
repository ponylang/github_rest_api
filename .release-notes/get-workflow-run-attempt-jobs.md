## List jobs for a workflow run attempt

You can now inspect the jobs from a specific attempt after a workflow rerun. Pass the run ID and the attempt number. The first attempt is 1.

```pony
GetWorkflowRunAttemptJobs("owner", "repo", run.id, 1, creds)
run.get_attempt_jobs(1)
```

Both calls return a promise for a page of `WorkflowJob` values or a `RequestError`. Use `next_page()` for more jobs.
