## Fetch a workflow run attempt

You can now check an earlier result after a workflow rerun. Pass the run ID and the attempt number. The first attempt is 1.

```pony
GetWorkflowRunAttempt("owner", "repo", run.id, 1, creds)
run.get_attempt(1)
```

Both calls return a promise for a `WorkflowRunAttempt` or a `RequestError`. Read `status` and `conclusion` for the result. Call `get_jobs()` on the attempt to list its jobs, even after another rerun. For jobs across all attempts, call `GetWorkflowRunJobs` with `AllWorkflowJobs`.
