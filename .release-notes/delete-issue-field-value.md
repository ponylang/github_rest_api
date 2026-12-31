## Delete one issue field value

Use `DeleteIssueFieldValue` to clear one field on an issue. The other assignments and the field definition remain. Pass the numeric field ID from `IssueFieldValue.issue_field_id`.

```pony
let pending = DeleteIssueFieldValue(
  owner,
  repo
  where number = number,
  field_id = field_id,
  creds = creds)
```

If you have the issue, use its `delete_field_value` method.

```pony
let pending = issue.delete_field_value(field_id)
```

Both calls return a promise for `Deleted` or a request error. GitHub returns 404 if the field has no value on this issue. The promise then resolves to `UnexpectedStatus`. Check the current value before retrying a failed request. A retry can delete a newer assignment.
