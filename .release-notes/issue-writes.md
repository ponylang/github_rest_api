## Create, edit, close, and reopen issues

You can now file an issue with `CreateIssue` or `Repository.create_issue()`. For example, a build monitor can file a report with a label and an assignee.

```pony
repo.create_issue("Build failed", "The test timed out.", ["ci"], ["octocat"])
```

Use `UpdateIssue` or `Issue.update()` to change the title or body, set a milestone or issue type, or close and reopen the issue. Both operations return a promise that resolves to the updated `Issue` or a `RequestError`.

```pony
issue.update(where new_state = StateClosed)
```

Omit labels and assignees to keep the current sets. Each array you supply replaces the entire set. An empty array clears it.
