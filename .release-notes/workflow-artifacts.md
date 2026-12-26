## Inspect GitHub Actions artifacts

Use `GetRepositoryWorkflowArtifacts` or `repo.get_workflow_artifacts()` to find artifacts across workflow runs. For one run, use `GetWorkflowRunArtifacts` or `run.get_artifacts()`. Pass `where artifact_name = "build"` to list only artifacts named `build`.

Fetch metadata by ID with `GetWorkflowArtifact` or `repo.get_workflow_artifact(id)`. Each `WorkflowArtifact` includes the size in bytes and expiration status. GitHub can also return the digest and the ID of the run that produced the artifact.
