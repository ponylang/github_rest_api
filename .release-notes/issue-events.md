## List events for an issue

You can now see who changed an issue or pull request and when. For example, you can check when a bot added or removed a label.

```pony
// With a repository and issue number
GetIssueEvents("ponylang", "github_rest_api", 363, creds)

// With an Issue for the same pull request
issue.get_events()
```

Each page contains `IssueEvent` values. Follow `next_page` to read the rest of the history.
