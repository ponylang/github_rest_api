## List and inspect pull request reviews

You can now list reviews on a pull request, fetch a review by ID, and read the inline comments that belong to that review. Each `PullRequestReview` includes the reviewer, state, summary, commit ID and submission time. A pending review can lack a submission time. If GitHub no longer has the commit, the commit ID can be `None`.

Each pair shows two ways to make the same request.

```pony
GetPullRequestReviews("ponylang", "ponyc", 5787, creds)
pr.get_reviews()

GetPullRequestReview("ponylang", "ponyc", 5787, 5612643745, creds)
pr.get_review(5612643745)

GetPullRequestReviewCommentsForReview(
  "ponylang", "ponyc", 5787, 5612643745, creds)
review.get_comments()
```

Use `pr.get_review_comments()` to read inline comments across all reviews on the pull request.
