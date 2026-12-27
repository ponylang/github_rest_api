## Rerun or cancel GitHub Actions workflow runs

Use `RerunWorkflowRun`, `RerunFailedWorkflowJobs` or `CancelWorkflowRun` with a run ID. On a `WorkflowRun`, use `rerun`, `rerun_failed_jobs` or `cancel`.

A `WorkflowRun` retains its credentials. Code that receives the object can use those credentials to request a rerun or cancel the entire run. Use read-only credentials when sharing runs for inspection. The write methods act on the run at `url`, even if a new attempt has started.

```pony
run.rerun_failed_jobs()
```

This call reruns failed jobs and their dependent jobs. Both rerun operations accept `enable_debug_logging`. It defaults to `false`. `WorkflowRunRequestAccepted` means GitHub accepted the request. Fetch the run to check the outcome before you retry.
