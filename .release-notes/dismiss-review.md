## Dismiss a pull request review

You can now dismiss a submitted review and explain why it no longer applies. Dismissal can change whether the pull request can merge.

```pony
DismissPullRequestReview(
  "owner", "repo", 7, 401, "The latest commit fixes the issue.", creds)
```

If you already have a `PullRequestReview`, call `review.dismiss(message)`. Both forms return the review from GitHub on success. The original object stays unchanged.

`PullRequestReview` stores the credentials you supply. Code that receives the review can now use those credentials to dismiss it. Use read-only credentials when you share a review for inspection.
