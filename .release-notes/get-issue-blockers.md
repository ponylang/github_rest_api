## List issues that block an issue

You can now list the issues that block an issue with `GetIssueBlockers(owner, repo, number, creds)` or `issue.get_blockers()`. Pass the blocked issue number to `GetIssueBlockers`. Use `next_page` to fetch more blockers.

A blocker can belong to another repository. Use each blocker's `repository_url` and `number` together to identify it.
