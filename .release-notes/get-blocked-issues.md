## List issues blocked by an issue

You can now list the issues that an issue blocks with `GetBlockedIssues(owner, repo, number, creds)` or `issue.get_blocked_issues()`. Pass the blocking issue number to `GetBlockedIssues`. Use `next_page` to fetch more results.

If issue A blocks only issue B, call `get_blocked_issues()` on A. On success, the promise resolves to a page that includes B. To find A from B, call `get_blockers()` on B.
