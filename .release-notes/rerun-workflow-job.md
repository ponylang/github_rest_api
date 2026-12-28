## Rerun a workflow job

You can now rerun a single GitHub Actions job and its dependent jobs. Pass the job ID from `GetWorkflowRunJobs`. A rerun can repeat side effects. Use only one of these calls.

```pony
RerunWorkflowJob("owner", "repo", job.id, creds)
```

If you already have a `Repository`, use its method instead.

```pony
repo.rerun_workflow_job(job.id)
```

Both calls return a promise for `WorkflowRunRequestAccepted` or a `RequestError`. Check the run for the result. To include runner and step diagnostics, set `enable_debug_logging` to `true`.
