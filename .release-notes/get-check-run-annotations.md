## List check run annotations

You can now read the diagnostics that a check run reports. Pass a check run ID from `GetCommitCheckRuns`.

```pony
GetCheckRunAnnotations("owner", "repo", check.id, creds)
repo.get_check_run_annotations(check.id)
```

Both calls return a promise for a page of `CheckRunAnnotation` values or a `RequestError`. Use `next_page()` to read more annotations.
