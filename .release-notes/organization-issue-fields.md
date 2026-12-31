## List organization issue fields

Use `GetOrganizationIssueFields` to find the ID and available choices for an issue field such as Priority, even if no issue has a value yet.

```pony
let pending = GetOrganizationIssueFields("ponylang", creds)
```

If you have a `GitHub` object, use its `get_org_issue_fields` method.

```pony
let pending = github.get_org_issue_fields("ponylang")
```

Both calls return a promise for an array of `OrganizationIssueField` objects or a request error. If the field list or an options array contains a `null` entry, the promise resolves to `ConversionFailed`. A fine-grained token needs read access to Issue Fields for the organization. A classic token needs `read:org`.
