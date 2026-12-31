## Update one issue field

Use `UpdateIssueFieldValue` to set one field without replacing the other assignments. For example, to set Priority to High, pass the numeric field ID and the option name. You can look up both with `GetOrganizationIssueFields`.

```pony
let pending = UpdateIssueFieldValue(owner, repo, number, priority_id, "High", creds)
```

If you have the issue, use its `update_field_value` method.

```pony
let pending = issue.update_field_value(priority_id, "High")
```

Both calls return a promise for the current array of `IssueFieldValue` objects or a request error. Check the issue before retrying a failed call. GitHub can apply the change even if the response fails to convert.
