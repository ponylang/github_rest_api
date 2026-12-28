## Delete a pending pull request review

You can now discard a review before you submit it. Use either call.

```pony
DeletePendingPullRequestReview("owner", "repo", number, review.id, creds)
review.delete()
```

Both calls return a promise for the deleted `PullRequestReview` or a `RequestError`. GitHub checks whether the review is still pending. Check GitHub before retrying a failed deletion.
