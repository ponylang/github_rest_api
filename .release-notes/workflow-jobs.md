## Inspect GitHub Actions jobs and steps

Use `GetWorkflowRunJobs` or `run.get_jobs()` to find which jobs failed in a workflow run. GitHub applies the `latest` filter by default. To include earlier attempts, call

```pony
run.get_jobs(where filter = AllWorkflowJobs)
```

Each `WorkflowJob` includes the steps that GitHub reports. Check each step's `conclusion` to see where the job failed. Use `GetWorkflowJob` or `repo.get_workflow_job(job.id)` to fetch one job again.
