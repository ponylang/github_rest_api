## Start a GitHub Actions workflow

You can now start a workflow and get the ID and URLs of the run that GitHub created. Use `DispatchWorkflow` or call `dispatch_workflow` on a `Repository`. Pass the workflow file name or its decimal ID as a string, then the branch or tag name.

For example, to start a workflow with a boolean input and an integer input, call

```pony
repo.dispatch_workflow("build.yml", "main", [("fast", true); ("jobs", I64(2))])
```

You can also pass string inputs. The promise resolves to a `WorkflowDispatch` or a request error. Use `workflow_run_id` to identify the run, `run_url` for the API or `html_url` to follow the run in a browser. Check recent runs before retrying a failed request.
