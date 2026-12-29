## Get the parent of an issue

You can now fetch the parent of a sub-issue with `GetParentIssue(owner, repo, number, creds)` or `issue.get_parent_issue()`. Use the sub-issue number for `number`. The parent can belong to another repository.

GitHub can return 404 when the issue has no parent or when the issue itself is missing. In both cases you get `UnexpectedStatus` with the response body.
