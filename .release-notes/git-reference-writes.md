## Create, update and delete Git references

Use `CreateGitReference`, `UpdateGitReference` and `DeleteGitReference` to manage branches and tags. The corresponding `Repository` methods are `create_git_reference`, `update_git_reference` and `delete_git_reference`.

```pony
repository.create_git_reference("heads/topic", sha)
```

Omit `refs/` from the name. Updates require a fast-forward by default. Setting `force` to `true` can discard work. Deletion does not check the current SHA. Check the reference before you retry a failed request.
