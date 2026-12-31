## List issue field values

Use `GetIssueFieldValues` to read the fields assigned to an issue. For a single-select field such as Priority, `value` holds the option ID. Use `single_select_option` to read the option name.

```pony
let pending = GetIssueFieldValues(owner, repo, number, creds)
```

If you already have the issue, you can make the same request with its `get_field_values` method.

```pony
let pending = issue.get_field_values()
```

Both calls return a promise that resolves to a page of `IssueFieldValue` objects or a request error. Use `next_page` to follow any additional pages.

A null `value` causes `ConversionFailed` for the whole page.
