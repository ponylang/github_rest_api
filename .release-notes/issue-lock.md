## Lock and unlock issue conversations

Use `LockIssue` or `Issue.lock` to lock an issue or pull request conversation. You can supply a reason or omit it.

```pony
issue.lock(LockResolved)
```

Use `UnlockIssue` or `Issue.unlock` to allow comments again. Both operations return a promise that resolves to `Deleted` on success. The issue stays in place.
