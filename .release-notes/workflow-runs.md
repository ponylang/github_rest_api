## List and fetch GitHub Actions workflow runs

Use `GetWorkflowRun` to check a run by ID. If you have a `Repository` and a `WorkflowDispatch`, call `repo.get_workflow_run(dispatch.workflow_run_id)`. Check the run's `conclusion` to see whether it succeeded. A run can finish without succeeding.

Use `GetRepositoryWorkflowRuns` or `repo.get_workflow_runs()` to list runs. You can filter by branch, event and head commit SHA. For example, to list runs for a commit, call

```pony
repo.get_workflow_runs(where head_sha = sha)
```
