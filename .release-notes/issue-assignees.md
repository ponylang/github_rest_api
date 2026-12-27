## Add and remove issue assignees

You can change individual assignments on an issue or pull request without replacing the other assignees. Use `AddIssueAssignees` or `RemoveIssueAssignees`, or call `add_assignees` or `remove_assignees` on an `Issue`.

```pony
issue.add_assignees(["octocat"])
```

Check `assignees` on the returned `Issue` to see who is assigned. An empty array means no assignments. `None` means GitHub omitted the list or returned `null`. A malformed list or user now causes `ConversionFailed` for the issue or the page that contains it. Check the issue before you retry a write.
