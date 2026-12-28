## Delete a workflow artifact

You can now permanently delete an individual GitHub Actions artifact. Check its name and run before you use its ID. Choose one of these calls.

```pony
DeleteWorkflowArtifact("owner", "repo", artifact.id, creds)
repo.delete_workflow_artifact(artifact.id)
```

Both calls return a promise for `Deleted` or a `RequestError`. A fine-grained token needs write access to Actions.
