## Update a pull request review summary

You can now correct the summary of an existing review. Choose either call.

```pony
UpdatePullRequestReview("owner", "repo", number, review.id, "Revised summary", creds)
review.update("Revised summary")
```

Both calls return a promise for the updated `PullRequestReview` or a `RequestError`. The original object and inline comments stay unchanged. Check GitHub before retrying a failed write.
