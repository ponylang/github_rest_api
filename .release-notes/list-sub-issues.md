## List sub-issues

You can now list the direct sub-issues of an issue with `GetSubIssues(owner, repo, number, creds)` or `issue.get_sub_issues()`. Pass the parent issue number to `GetSubIssues`. Use `next_page` to fetch more results.

A sub-issue can belong to a different repository. Use each returned issue's `repository_url` and `number` together to identify it. To go one level deeper, call `get_sub_issues()` on that issue.
