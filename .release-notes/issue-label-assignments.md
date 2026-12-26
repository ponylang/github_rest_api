## Change label assignments on issues and pull requests

You can now add labels, replace the set or detach a single label. The result contains the labels GitHub returns as an immutable array. The original `Issue` stays unchanged.

To keep the existing assignments and add two labels, use `add_labels`.

```pony
issue.add_labels(["bug"; "triage"])
```

To set `bug` as the only label, use `set_labels`.

```pony
issue.set_labels(["bug"])
```

To detach `bug` from this issue, use `remove_label`.

```pony
issue.remove_label("bug")
```

Use `Label.delete` only when you intend to delete the label across the repository.

You can also call `AddIssueLabels`, `SetIssueLabels` and `RemoveIssueLabel` with an issue or pull request number.

For callers of the `request` package, `JSONRequester.delete` sends a DELETE request without a body and expects a JSON response with HTTP 200.
