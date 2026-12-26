## Manage pull request review comments

You can now list, fetch, create, reply to, update, and delete inline pull request review comments. A new `PullRequestReviewComment` model exposes each comment's diff metadata, file path, commit SHAs, body, author, line information, and URLs, and `PullRequestReviewCommentJSONConverter` converts review comment JSON into a `PullRequestReviewComment`.

Each pair of calls below shows two ways to perform the same operation. Choose one call from each pair.

Use `GetRepositoryPullRequestReviewComments` or `Repository.get_pull_request_review_comments()` to list review comments across a repository, `GetPullRequestReviewComments` or `PullRequest.get_review_comments()` to list review comments on one pull request, and `GetPullRequestReviewComment` or `Repository.get_pull_request_review_comment()` to fetch a single review comment by ID. You can sort and filter lists with `PullRequestReviewCommentSort` (`SortByCreated` or `SortByUpdated`), `SortDirection`, `since`, and `PerPage`.

```pony
GetRepositoryPullRequestReviewComments(
  "ponylang", "ponyc", creds where sort = SortByUpdated, direction = SortDescending)
repo.get_pull_request_review_comments(
  where sort = SortByUpdated, direction = SortDescending)

GetPullRequestReviewComments("ponylang", "ponyc", 5787, creds)
pr.get_review_comments()

GetPullRequestReviewComment("ponylang", "ponyc", 4364777476, creds)
repo.get_pull_request_review_comment(4364777476)
```

Use `CreatePullRequestReviewComment` or `PullRequest.create_review_comment()` with a `ReviewCommentTarget` (`LineComment`, `MultiLineComment`, or `FileComment`) to post a new review comment. Line and range targets default to `DiffSideRight`. Pass `DiffSideLeft` to comment on the left side. `FileComment` takes no side. Use `CreatePullRequestReviewCommentReply` or `PullRequestReviewComment.reply()` to reply to a top-level review comment, `UpdatePullRequestReviewComment` or `PullRequestReviewComment.update()` to replace its text, and `DeletePullRequestReviewComment` or `PullRequestReviewComment.delete()` to delete it.

```pony
CreatePullRequestReviewComment(
  owner, repo_name, 7, "Needs check", sha, "src/a.pony", LineComment(42), creds)
// Or use pr.create_review_comment("Needs check", sha, "src/a.pony", LineComment(42))

CreatePullRequestReviewCommentReply(owner, repo_name, 7, 301, "Fixed", creds)
// Or use comment.reply("Fixed")

UpdatePullRequestReviewComment(owner, repo_name, 301, "Updated", creds)
// Or use comment.update("Updated")

DeletePullRequestReviewComment(owner, repo_name, 301, creds)
// Or use comment.delete()
```
