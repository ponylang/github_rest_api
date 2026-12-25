## Inspect, update, and manage repository and issue labels

You can now fetch a single repository label by name with `GetLabel` or `Repository.get_label()`, and list repository labels through `Repository.get_labels()`. `GetRepositoryLabels` now accepts an optional `PerPage` page size, and `Repository.get_labels()` accepts one too.

```pony
GetLabel(owner, repo, "bug", creds)
repo.get_label("bug")
repo.get_labels()
```

You can now rename a label or change its color or description with `UpdateLabel` or `Label.update()`, omitting fields you want to leave unchanged. You can also delete a fetched label directly with `Label.delete()`.

```pony
UpdateLabel(owner, repo, "bug", creds where new_name = "defect", color = "d73a4a")
label.update(where new_name = "defect", new_color = "d73a4a")
label.delete()
```

Use `GetIssueLabels` or `Issue.get_labels()` to list the labels on an issue or pull request as a paginated list, and `RemoveAllIssueLabels` or `Issue.remove_all_labels()` to remove every label from an issue or pull request.

```pony
GetIssueLabels(owner, repo, number, creds)
issue.get_labels()

RemoveAllIssueLabels(owner, repo, number, creds)
issue.remove_all_labels()
```
