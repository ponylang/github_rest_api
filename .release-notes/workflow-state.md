## Enable and disable GitHub Actions workflows

You can now disable a workflow during maintenance. Check `Workflow.state` first. If the workflow is active, pass its file name or decimal ID as a string to `DisableWorkflow`.

```pony
DisableWorkflow("owner", "repo", "pr.yml", creds)
```

The `Deleted` result means GitHub returned 204. The workflow stays in place. After maintenance, call `EnableWorkflow` with the same arguments only if you disabled the workflow for this maintenance.

If you already have a `Workflow`, use `workflow.disable()` or `workflow.enable()`. Fetch the workflow again to see its current state.

Code that receives a `Workflow` can now use its credentials to enable or disable the workflow. Use read-only credentials when you share a workflow for inspection.
