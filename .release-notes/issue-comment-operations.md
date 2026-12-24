## Find, edit, and delete issue and pull request comments

You can now list conversation comments across a repository’s issues and pull requests. For example, to find recent activity, request the most recently updated comments first.

```pony
GetRepositoryIssueComments(owner, repo, creds, SortByUpdated, SortDescending)
```

If you know the comment ID, you can fetch the comment directly, replace its text, or delete it. Use the ID at the end of the comment’s API URL, which identifies the comment within GitHub.

```pony
GetIssueComment(owner, repo, comment_id, creds)
UpdateIssueComment(owner, repo, comment_id, "Build passed", creds)
```

You can also call `get_issue_comments()` or `get_issue_comment(comment_id)` on a `Repository`. Each `IssueComment` now has `update(new_body)` and `delete()` methods. For direct deletion, use `DeleteIssueComment(owner, repo, comment_id, creds)`. These operations exclude inline code review comments.
