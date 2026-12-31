## Reprioritize a sub-issue

Use `ReprioritizeSubIssue` to move one child before or after another. Pass the parent's issue number and the numeric IDs of the two children.

```pony
let pending = ReprioritizeSubIssue(
  owner, repo, parent.number, child.id, BeforeSubIssue(sibling.id), creds)
```

If you have the parent issue, you can make the same move with `parent.reprioritize_sub_issue`.

```pony
let pending = parent.reprioritize_sub_issue(child.id, BeforeSubIssue(sibling.id))
```

To move the child after its sibling, use `AfterSubIssue(sibling.id)` in either call.

Use a token with Issues write permission. Both calls return a promise that resolves to the `Issue` in GitHub's response or a request error. Check the order on GitHub before retrying a write that may have succeeded.
