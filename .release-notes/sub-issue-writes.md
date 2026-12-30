## Add and remove sub-issues

Use `AddSubIssue` or `parent.add_sub_issue` to attach an existing child issue. Pass the child's numeric `id`. The two repositories must have the same owner. Set `replace_parent` to true only if you intend to move the child from another parent.

```pony
let pending = AddSubIssue(owner, repo, parent.number, child.id, creds)
```

To detach the child, use `RemoveSubIssue` or `parent.remove_sub_issue`. Both issues remain.

```pony
let pending = parent.remove_sub_issue(child.id)
```

Both operations require Issues write permission. Each returns a promise that resolves to the `Issue` in GitHub's response or a request error. Check the parent's sub-issues before retrying a write that may have succeeded.
