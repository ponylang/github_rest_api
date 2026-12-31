## Add and remove issue blockers

Use `AddIssueBlocker` to record that one issue blocks another. Pass the number of the blocked issue and the ID of the blocking issue.

```pony
let pending = AddIssueBlocker(owner, repo, blocked.number, blocker.id, creds)
```

If you have both issues, call `blocked.add_blocker(blocker.id)`. To remove the dependency, use `RemoveIssueBlocker` or call `remove_blocker` on the blocked issue. Both issues remain.

```pony
let pending = blocked.remove_blocker(blocker.id)
```

Both operations require Issues write permission. Each returns a promise that resolves to the `Issue` in GitHub's response or a request error. Check the blockers before retrying a write that may have succeeded.
