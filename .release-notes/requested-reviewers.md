## Manage pull request review requests

You can now see which users and teams still have a review request. Call `GetRequestedReviewers` or `pr.get_requested_reviewers()` for the outstanding requests. Use `GetPullRequestReviews` for submitted reviews.

To request a review from a user and a team, pass the user login and the team slug.

```pony
pr.request_reviewers(["alex"], ["maintainers"])
```

Use `pr.rerequest_reviewers` to ask for another review or `pr.remove_requested_reviewers` to withdraw an outstanding request. The corresponding operations are `RequestPullRequestReviewers`, `RerequestPullRequestReviewers` and `RemoveRequestedReviewers`. Each returns the updated pull request. Requests and repeat requests send notifications. Check GitHub before retrying a failed request.

For callers of the `request` package, `JSONRequester.delete_with_body` sends a DELETE request with a body and expects a JSON response with HTTP 200.
