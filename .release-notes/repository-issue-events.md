## List issue events for a repository

You can now track activity across a repository's issues and pull requests in one request per page.

```pony
// With an owner and repository name
GetRepositoryIssueEvents("ponylang", "github_rest_api", creds)

// With a Repository for the same project
repo.get_issue_events()
```

Check `IssueEvent.issue` for the affected issue or pull request. You get `None` if GitHub omits the issue or returns null.

Previously, `IssueEventJSONConverter` ignored `issue`. If an event contains a malformed issue, `GetIssueEvents` and `GetRepositoryIssueEvents` now return `ConversionFailed` for the whole page. If you build JSON by hand, omit `issue` or supply a valid issue instead of a placeholder object.
