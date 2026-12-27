## Find GitHub Actions workflows and their runs

Use `GetRepositoryWorkflows` or `Repository.get_workflows` to list workflows and check which ones are active. Use `GetWorkflow` or `Repository.get_workflow` to look up a workflow by file name or decimal ID string.

`GetWorkflowRuns` and `Workflow.get_runs` list runs for one workflow. You can filter by branch, event and head commit SHA.

```pony
GetWorkflowRuns(
  "ponylang", "github_rest_api", "pr.yml", creds where event = "pull_request")
```
