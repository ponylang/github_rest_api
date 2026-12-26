## Read the merge timestamp on a pull request

Use `PullRequest.merged_at` to see when GitHub merged a pull request. For example, you can find merged pull requests on a page from `GetCommitPullRequests` without sending a separate request for each one.

```pony
for pr in page.results.values() do
  match pr.merged_at
  | let timestamp: String =>
    env.out.print("#" + pr.number.string() + " merged at " + timestamp)
  end
end
```

The timestamp describes the pull request when GitHub sent the response. Call `is_merged()` to check its current status.

If you construct a `PullRequest`, the new final argument defaults to `None`. If you convert JSON, a missing or null `merged_at` gives `None`. The converter rejects other values unless they are strings.
