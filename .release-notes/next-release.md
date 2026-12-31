## Look up GitHub users by login, account ID, or token

You can now fetch a `User` directly. Use the account ID to find a user after a login change. For the authenticated lookup, use credentials that include a user token, such as a personal access token.

```pony
let github = GitHub(creds)
github.get_user("octocat")
github.get_user_by_id(583231)
github.get_authenticated_user()
```

The corresponding operations are `GetUser`, `GetUserByID`, and `GetAuthenticatedUser`. Each returns a promise for a `User` or a `RequestError`.

## List followers and followed accounts

You can list the accounts that follow a user and the accounts that user follows. If you already have a `User`, call `get_followers()` or `get_following()` on it. Each lookup returns a promise for a `PaginatedList[User]` or a `RequestError`. Use `next_page()` to fetch the next page.

```pony
GetUserFollowers("octocat", creds)
GetUserFollowing("octocat", creds)
```

With a user token, you can fetch your own lists without looking up your login first.

```pony
let github = GitHub(creds)
github.get_authenticated_user_followers()
github.get_authenticated_user_following()
```

## Find releases by tag or ID, get the latest release, and list releases

You can now fetch a release to read its notes or find downloadable assets. Ask GitHub for the latest published release, look up a specific version, or page through the release history.

```pony
GetLatestRelease("ponylang", "github_rest_api", creds)
GetReleaseByTag("ponylang", "github_rest_api", "0.16.0", creds)
GetRelease("ponylang", "github_rest_api", 477082707, creds)
GetRepositoryReleases("ponylang", "github_rest_api", creds)
```

If you already have a `Repository`, use its methods for the same lookups.

```pony
repo.get_latest_release()
repo.get_release_by_tag("0.16.0")
repo.get_release(477082707)
repo.get_releases()
```

## Find, edit, and delete issue and pull request comments

You can now list conversation comments across a repository’s issues and pull requests. For example, to find recent activity, request the most recently updated comments first.

```pony
GetRepositoryIssueComments(owner, repo, creds, SortByUpdated, SortDescending)
```

If you know the comment ID, you can fetch the comment directly, replace its text, or delete it. Use the ID at the end of the comment’s API URL, which identifies the comment within GitHub.

```pony
GetIssueComment(owner, repo, comment_id, creds)
UpdateIssueComment(owner, repo, comment_id, "Build passed", creds)
```

You can also call `get_issue_comments()` or `get_issue_comment(comment_id)` on a `Repository`. Each `IssueComment` now has `update(new_body)` and `delete()` methods. For direct deletion, use `DeleteIssueComment(owner, repo, comment_id, creds)`. These operations exclude inline code review comments.

## Find pull requests by branch and join their conversations

You can now list pull requests with `GetRepositoryPullRequests` or `Repository.get_pull_requests()`. Both return a promise that resolves to a page of pull requests or a `RequestError`. For example, to find open pull requests that target `main`, with the most recently updated first, use

```pony
repo.get_pull_requests(where base = "main", sort = SortByUpdated)
```

Set `head` to an owner and branch such as `"octocat:fix"` to filter by source branch. Use `StateClosed` or `StateAll` to include closed pull requests.

Each `PullRequest` now has `get_comments()` and `create_comment(text)` for the conversation on the pull request. Inline review comments use a separate API.

## Create, edit, close, and reopen issues

You can now file an issue with `CreateIssue` or `Repository.create_issue()`. For example, a build monitor can file a report with a label and an assignee.

```pony
repo.create_issue("Build failed", "The test timed out.", ["ci"], ["octocat"])
```

Use `UpdateIssue` or `Issue.update()` to change the title or body, set a milestone or issue type, or close and reopen the issue. Both operations return a promise that resolves to the updated `Issue` or a `RequestError`.

```pony
issue.update(where new_state = StateClosed)
```

Omit labels and assignees to keep the current sets. Each array you supply replaces the entire set. An empty array clears it.

## Open and update pull requests

You can now open a pull request with `CreatePullRequest` or `Repository.create_pull_request()`. This example opens a draft from `fix` into `main`.

```pony
repo.create_pull_request("Fix the build", "fix", "main" where draft = true)
```

Use `UpdatePullRequest` or `PullRequest.update()` to change the title, body, target branch, or maintainer permissions. You can also close or reopen a pull request. Omit fields you want to leave unchanged.

```pony
pr.update(where new_state = StateClosed)
```

## Update and delete releases

You can now update an existing release with `UpdateRelease` or `Release.update()`. Omit fields you want to leave unchanged, or pass `false` for `draft` (or `new_draft`) to publish a draft release. Publishing a non-prerelease draft marks it as the repository's latest release on GitHub.

```pony
UpdateRelease(owner, repo, release_id, creds where name = "0.17.0", draft = false)
release.update(where new_name = "0.17.0", new_draft = false)
```

Use `DeleteRelease` or `Release.delete()` to delete a release. Deleting a release removes the GitHub release record and leaves the Git tag in the repository.

```pony
DeleteRelease(owner, repo, release_id, creds)
release.delete()
```

## List, inspect, update, and delete release assets

You can now list a release's assets as a paginated list with `GetReleaseAssets` or `Release.get_assets()`. Use `MakePerPage` to set the page size and `next_page()` to fetch additional pages when a release has more assets than the inline `Release.assets` array.

```pony
GetReleaseAssets(owner, repo, release_id, creds)
release.get_assets()
```

Use `GetReleaseAsset` or `Repository.get_release_asset()` to fetch metadata for a single asset by its numeric ID. Both return an `Asset`. Use `Asset.download` or `DownloadReleaseAsset` to download the file bytes.

```pony
GetReleaseAsset(owner, repo, asset_id, creds)
repo.get_release_asset(asset_id)
```

You can now rename an asset or change its display label with `UpdateReleaseAsset` or `Asset.update()`, omitting fields you want to leave unchanged. Use `DeleteReleaseAsset` or `Asset.delete()` to remove an asset from its release.

```pony
UpdateReleaseAsset(owner, repo, asset_id, creds where name = "app.tar.gz", label = "Linux binary")
asset.update(where new_name = "app.tar.gz", new_label = "Linux binary")

DeleteReleaseAsset(owner, repo, asset_id, creds)
asset.delete()
```

## Inspect, update, and manage repository and issue labels

You can now fetch a single repository label by name with `GetLabel` or `Repository.get_label()`, and list repository labels through `Repository.get_labels()`. `GetRepositoryLabels` now accepts an optional `PerPage` page size, and `Repository.get_labels()` accepts one too.

```pony
GetLabel(owner, repo, "bug", creds)
repo.get_label("bug")
repo.get_labels()
```

You can now rename a label or change its color or description with `UpdateLabel` or `Label.update()`, omitting fields you want to leave unchanged. You can also delete a fetched label directly with `Label.delete()`.

```pony
UpdateLabel(owner, repo, "bug", creds where new_name = "defect", color = "d73a4a")
label.update(where new_name = "defect", new_color = "d73a4a")
label.delete()
```

Use `GetIssueLabels` or `Issue.get_labels()` to list the labels on an issue or pull request as a paginated list, and `RemoveAllIssueLabels` or `Issue.remove_all_labels()` to remove every label from an issue or pull request.

```pony
GetIssueLabels(owner, repo, number, creds)
issue.get_labels()

RemoveAllIssueLabels(owner, repo, number, creds)
issue.remove_all_labels()
```

## List user repositories, forks, and assignees

You can now list public repositories for a user with `GetUserRepositories` or `User.get_repos()`, and list repositories visible to the authenticated user with `GetAuthenticatedUserRepositories` or `GitHub.get_authenticated_user_repos()`. All of these listing operations, along with `GetOrganizationRepositories` and `GitHub.get_org_repos()`, accept an optional `PerPage` page size.

```pony
GetUserRepositories("octocat", creds)
user.get_repos()

GetAuthenticatedUserRepositories(creds)
github.get_authenticated_user_repos()
```

You can now list forks of a repository with `GetRepositoryForks` or `Repository.get_forks()`.

```pony
GetRepositoryForks(owner, repo, creds)
repository.get_forks()
```

You can also list users who can be assigned to issues in a repository with `GetRepositoryAssignees` or `Repository.get_assignees()`, and check whether a specific user is assignable with `CheckRepositoryAssignee` or `Repository.can_assign()`.

```pony
GetRepositoryAssignees(owner, repo, creds)
repository.get_assignees()

CheckRepositoryAssignee(owner, repo, "octocat", creds)
repository.can_assign("octocat")
```

Boolean status checks (`CheckGistStar`, `Gist.is_starred()`, `CheckRepositoryAssignee`, `Repository.can_assign()`, and `request.CheckRequester`) now follow up to 5 same-origin HTTP 301, 302, 307, or 308 redirects, matching the other request actors. Cross-origin, invalid, or excess redirects now fail with `RedirectRefused` instead of treating every 3xx response as `UnexpectedStatus`.

## Check pull request merge status and list commit pull requests

You can now check whether a pull request has been merged with `CheckPullRequestMerged` or `PullRequest.is_merged()`. Both return a promise that resolves to `true` on HTTP 204 and `false` on HTTP 404.

```pony
CheckPullRequestMerged(owner, repo, 272, creds)
pull_request.is_merged()
```

You can also list pull requests associated with a commit as a paginated list with `GetCommitPullRequests` or `Commit.get_pull_requests()`. Both accept an optional `PerPage` page size.

```pony
GetCommitPullRequests(owner, repo, sha, creds)
commit.get_pull_requests()
```

## List and inspect repository branches and tags

You can now list repository branches with `GetRepositoryBranches` or `Repository.get_branches()`, and fetch a single branch by name with `GetBranch` or `Repository.get_branch()`. Each returned `Branch` exposes its `name`, `commit_sha`, `commit_url`, and `protected` flag, and provides `get_commit()` to fetch the full `Commit`.

```pony
GetRepositoryBranches(owner, repo, creds)
repository.get_branches()

GetBranch(owner, repo, "main", creds)
repository.get_branch("main")
branch.get_commit()
```

You can also list repository tags with `GetRepositoryTags` or `Repository.get_tags()`. Each returned `Tag` exposes its `name`, `commit_sha`, `commit_url`, `zipball_url`, and `tarball_url`, and provides `get_commit()` to fetch the full `Commit`. Both branch listing and tag listing accept an optional `PerPage` page size.

```pony
GetRepositoryTags(owner, repo, creds)
repository.get_tags()
repo_tag.get_commit()
```

## Star repositories and list starred repositories

You can now star and unstar repositories or check whether the authenticated user has starred a repository with `StarRepository`, `UnstarRepository`, and `CheckRepositoryStar`, or with `Repository.star()`, `Repository.unstar()`, and `Repository.is_starred()`. Starring and unstarring return a promise that resolves to `Deleted` on HTTP 204; checking star status returns a promise that resolves to `true` on HTTP 204 and `false` on HTTP 404.

```pony
StarRepository("ponylang", "github_rest_api", creds)
UnstarRepository("ponylang", "github_rest_api", creds)
CheckRepositoryStar("ponylang", "github_rest_api", creds)

repo.star()
repo.unstar()
repo.is_starred()
```

You can also list starred repositories as a paginated list for the authenticated user with `GetAuthenticatedUserStarredRepositories` or `GitHub.get_authenticated_user_starred_repos()`, and for any user with `GetUserStarredRepositories` or `User.get_starred_repos()`. All four accept an optional `PerPage` page size.

```pony
GetAuthenticatedUserStarredRepositories(creds)
github.get_authenticated_user_starred_repos()

GetUserStarredRepositories("octocat", creds)
user.get_starred_repos()
```

## Manage repository milestones

You can now list, fetch, create, update, and delete repository milestones, and list the labels for issues in a milestone. A new `Milestone` model exposes each milestone's metadata, issue counts, URLs, and optional `description`, `closed_at`, and `due_on` fields. `MilestoneJSONConverter` parses milestone JSON into a `Milestone`.

Use `GetRepositoryMilestones` or `Repository.get_milestones()` to list milestones. You can filter and order results with `MilestoneState`, `MilestoneSort` (`SortByDueOn` or `SortByCompleteness`), `SortDirection`, and `PerPage`. Use `GetMilestone` or `Repository.get_milestone()` to fetch a single milestone by number.

```pony
GetRepositoryMilestones("ponylang", "ponyc", creds where state = StateAll)
repo.get_milestones(where state = StateAll)

GetMilestone("ponylang", "ponyc", 1, creds)
repo.get_milestone(1)
```

Use `CreateMilestone` or `Repository.create_milestone()` to create a milestone. Use `UpdateMilestone` or `Milestone.update()` to edit its title, state, description, or due date. Use `DeleteMilestone` or `Milestone.delete()` to delete a milestone. Use `GetMilestoneLabels` or `Milestone.get_labels()` to list labels on its issues.

```pony
CreateMilestone(owner, repo_name, "v1.0", creds)
repo.create_milestone("v1.0")

UpdateMilestone(owner, repo_name, 1, creds where title = "v1.1")
milestone.update(where new_title = "v1.1")

DeleteMilestone(owner, repo_name, 1, creds)
milestone.delete()

GetMilestoneLabels("ponylang", "ponyc", 1, creds)
milestone.get_labels()
```

## List repository and pull request commits

We've added operations and model methods for listing commits in a repository and commits on a pull request, returning paginated lists of `CommitSummary` values.

Commit list endpoints do not return per-commit changed files, so `CommitSummary` exposes `sha`, `git_commit`, `url`, `html_url`, and `comments_url`, along with `get_commit` to fetch the full `Commit` (including paginated `files`) and `get_pull_requests` to list pull requests associated with the commit.

```pony
GetRepositoryCommits(
  "ponylang", "github_rest_api", creds where sha = "main", path = "Makefile")
repo.get_commits(where sha = "main", path = "Makefile")

GetPullRequestCommits("ponylang", "github_rest_api", 274, creds)
pr.get_commits()

summary.get_commit()
summary.get_pull_requests()
```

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

## Compare commits

You can now compare two branches, tags, or commit SHAs. The result tells you how far the head is ahead of or behind the base. It also lists the commits that the head adds and up to 300 changed files.

Use either call to compare the same two revisions of `ponylang/github_rest_api`.

```pony
CompareCommits(
  "ponylang",
  "github_rest_api"
  where base = "cc7b172",
  head = "239a472",
  creds = creds)
repo.compare_commits(where base = "cc7b172", head = "239a472")
```

On success, read `comparison.commits.results` for the first page and call `comparison.commits.next_page()` for the next one. Keep `comparison.files` for the whole comparison. GitHub sends the files only on the first page.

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

## Create and submit pull request reviews

You can now approve changes, request changes or leave a summary on a pull request. To submit a new review immediately, use `CreatePullRequestReview` or `PullRequest.create_review`. Pass the SHA you reviewed to avoid approving a newer commit.

```pony
pr.create_review(ApproveReview, sha)
```

If you have a pending review, use `SubmitPullRequestReview` or `PullRequestReview.submit` to publish it with its inline comments.

```pony
review.submit(RequestReviewChanges("Please add a regression test."))
```

Use `CommentOnReview("I tested this on Linux.")` to leave a summary without approving or requesting changes. Check GitHub before retrying a failed request. GitHub can accept a review even if the response fails to convert.

For callers of the `request` package, `JSONRequester.post_ok` expects a JSON response with status 200. The existing `post` still expects 201.

## Merge pull requests

You can now merge a pull request with `MergePullRequest` or `PullRequest.merge`. Pass the head SHA you reviewed to require that the head still matches. GitHub returns HTTP 409 if the head differs. The base branch can still change. If you omit the SHA, GitHub can merge the latest head.

These calls show two ways to request the same squash merge. Use one of them.

```pony
MergePullRequest(owner, repo, number, creds, sha, SquashMerge)
pr.merge(sha, SquashMerge)
```

You can also select `MergeCommit` or `RebaseMerge`. A `PullRequestMergeResult` gives you the outcome, commit SHA and GitHub's message. This endpoint cannot merge stacked pull requests or use a merge queue.

For callers of the `request` package, `JSONRequester.put` sends a PUT request with a body and expects a JSON response with HTTP 200.

## Change label assignments on issues and pull requests

You can now add labels, replace the set or detach a single label. The result contains the labels GitHub returns as an immutable array. The original `Issue` stays unchanged.

To keep the existing assignments and add two labels, use `add_labels`.

```pony
issue.add_labels(["bug"; "triage"])
```

To set `bug` as the only label, use `set_labels`.

```pony
issue.set_labels(["bug"])
```

To detach `bug` from this issue, use `remove_label`.

```pony
issue.remove_label("bug")
```

Use `Label.delete` only when you intend to delete the label across the repository.

You can also call `AddIssueLabels`, `SetIssueLabels` and `RemoveIssueLabel` with an issue or pull request number.

For callers of the `request` package, `JSONRequester.delete` sends a DELETE request without a body and expects a JSON response with HTTP 200.

## Manage pull request review requests

You can now see which users and teams still have a review request. Call `GetRequestedReviewers` or `pr.get_requested_reviewers()` for the outstanding requests. Use `GetPullRequestReviews` for submitted reviews.

To request a review from a user and a team, pass the user login and the team slug.

```pony
pr.request_reviewers(["alex"], ["maintainers"])
```

Use `pr.rerequest_reviewers` to ask for another review or `pr.remove_requested_reviewers` to withdraw an outstanding request. The corresponding operations are `RequestPullRequestReviewers`, `RerequestPullRequestReviewers` and `RemoveRequestedReviewers`. Each returns the updated pull request. Requests and repeat requests send notifications. Check GitHub before retrying a failed request.

For callers of the `request` package, `JSONRequester.delete_with_body` sends a DELETE request with a body and expects a JSON response with HTTP 200.

## Upload release assets

You can now attach a file to a GitHub release. Pass the file name and bytes to `UploadReleaseAsset` or call `upload_asset` on a `Release`. Both return a promise for the new `Asset` or a request error.

```pony
release.upload_asset("version.txt", "1.2.3".array(), "Version")
```

The optional third argument to `upload_asset` sets the display label. The upload uses `application/octet-stream`. Allow memory for several file-sized buffers per upload, including TLS buffers. The 300-second deadline includes the upload. GitHub can process the request even after a timeout. Check the name, size and state of the assets on the release before retrying.

Use `JSONRequester.post_binary` in the `request` package for binary uploads that return HTTP 201 with a JSON response.

## Start a GitHub Actions workflow

You can now start a workflow and get the ID and URLs of the run that GitHub created. Use `DispatchWorkflow` or call `dispatch_workflow` on a `Repository`. Pass the workflow file name or its decimal ID as a string, then the branch or tag name.

For example, to start a workflow with a boolean input and an integer input, call

```pony
repo.dispatch_workflow("build.yml", "main", [("fast", true); ("jobs", I64(2))])
```

You can also pass string inputs. The promise resolves to a `WorkflowDispatch` or a request error. Use `workflow_run_id` to identify the run, `run_url` for the API or `html_url` to follow the run in a browser. Check recent runs before retrying a failed request.

## Find packages that an organization owns

You can now list an organization's GitHub packages by type with `GetOrganizationPackages`. For example, to list public container packages, call

```pony
GetOrganizationPackages(
  "ponylang", ContainerPackage, creds where visibility = PublicPackage)
```

Use `next_page()` on the result page to fetch more packages. To fetch a single package, pass its name to `GetOrganizationPackage`. Include any namespace and slash in the name. The library encodes the slash for you.

GitHub can omit the version count from list entries. `OrganizationPackage.version_count` is `None` when GitHub omits the count or sends a null value. Fetch the individual package to check its count.

## List and fetch versions of an organization package

Use `GetOrganizationPackageVersions` to list active versions of a package. If you already have an `OrganizationPackage`, call `pkg.get_versions()`. To list deleted versions, call `pkg.get_versions(where state = DeletedPackageVersion)`.

Each `PackageVersion` has an ID, name and creation date. Pass the ID to `GetOrganizationPackageVersion` or `pkg.get_version(id)` to fetch one version. For container images, `container_tags` gives you the tags. An empty array means the image has no tags. `None` means GitHub supplied no container data.

## Delete an organization package or one version

Use `DeleteOrganizationPackageVersion` to remove one version of a package. Pass the organization, package type, raw package name, version ID and credentials. For example, to remove one version of a container image, call

```pony
DeleteOrganizationPackageVersion(org, ContainerPackage, name, id, write_creds)
```

To delete the package and **all its versions**, use `DeleteOrganizationPackage`.

If you have an `OrganizationPackage`, call `pkg.delete_version(id)` or `pkg.delete()`. These methods use the credentials stored in the package. Use the operation primitives if you need a different token for deletion.

## List and fetch GitHub Actions workflow runs

Use `GetWorkflowRun` to check a run by ID. If you have a `Repository` and a `WorkflowDispatch`, call `repo.get_workflow_run(dispatch.workflow_run_id)`. Check the run's `conclusion` to see whether it succeeded. A run can finish without succeeding.

Use `GetRepositoryWorkflowRuns` or `repo.get_workflow_runs()` to list runs. You can filter by branch, event and head commit SHA. For example, to list runs for a commit, call

```pony
repo.get_workflow_runs(where head_sha = sha)
```

## Inspect GitHub Actions jobs and steps

Use `GetWorkflowRunJobs` or `run.get_jobs()` to find which jobs failed in a workflow run. GitHub applies the `latest` filter by default. To include earlier attempts, call

```pony
run.get_jobs(where filter = AllWorkflowJobs)
```

Each `WorkflowJob` includes the steps that GitHub reports. Check each step's `conclusion` to see where the job failed. Use `GetWorkflowJob` or `repo.get_workflow_job(job.id)` to fetch one job again.

## List and fetch check runs

Use `GetCommitCheckRuns` to list checks for a commit, branch or tag. If you have a `Commit` or `CommitSummary`, call `commit.get_check_runs()`. For example, to include earlier completed checks, call

```pony
commit.get_check_runs(where status = CompletedChecks, filter = AllCheckRuns)
```

A completed check can fail. Read its `conclusion` to see the result. Use `GetCheckRun` or `repo.get_check_run(check.id)` to fetch a check again. GitHub tracks commit statuses separately from check runs.

## Send a repository dispatch event

Use `CreateRepositoryDispatch` or `repo.create_dispatch` to notify workflows and webhooks that listen for `repository_dispatch`. For example, after you publish a package, send its version to a repository that uses it.

```pony
repo.create_dispatch("package-published", [("version", "1.2.3")])
```

The promise returns `Deleted` when GitHub accepts the event with a 204 response. It can also return a `RequestError`. Check for delivery before retrying. One event can start multiple workflows, and GitHub returns no run ID.

## Read commit status history and combined status

Use `GetCommitStatuses` to list reports from CI services, newest first. Use `GetCombinedCommitStatus` for GitHub's overall state and the latest status in each context. If you have a `Commit` or `CommitSummary`, call `commit.get_statuses()` or `commit.get_combined_status()`.

The combined state covers all contexts, even when the first page holds only some of them. GitHub reports `pending` when no service has posted a status. A commit with successful check runs can still have no statuses. Use `GetCommitCheckRuns` to read those checks.

## Post commit statuses

Use `CreateCommitStatus` or `Repository.create_commit_status` to report a CI result. For example, call `repo.create_commit_status(sha, StatePending, "ci/build")` when a build starts. Wait for that request to succeed so a late pending report cannot replace the result. Use the same SHA and context with `StateSuccess`, `StateFailure` or `StateError` when the build finishes.

GitHub creates a new report each time it accepts a request. Check the history with `GetCommitStatuses` before retrying a failed request. GitHub can accept the report even if the response never reaches you.

## Read the status of each file in a pull request

Use `file.status` to distinguish a new file from an edit to an existing file. For example, to print only new files on a page from `GetPullRequestFiles` or `PullRequest.get_files()`, use the following loop.

```pony
for file in page.results.values() do
  if file.status == "added" then
    env.out.print(file.filename)
  end
end
```

If you construct a `PullRequestFile` yourself, supply the status as the third argument. If you pass JSON to `PullRequestFileJSONConverter`, include a `status` string in each file object.

Before

```pony
let file = PullRequestFile(creds, "README.md")
```

After

```pony
let file = PullRequestFile(creds, "README.md", "modified")
```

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

## Allow five minutes for binary uploads

A binary upload can take longer than the usual 60 seconds. `UploadReleaseAsset`, `Release.upload_asset` and `JSONRequester.post_binary` have a 300-second deadline. The connection can still close after 60 seconds without activity.

The message for `RequestTimedOut` changed from “Request did not complete within 60 seconds” to “Request deadline exceeded” for all operations. If you check the text to detect a timeout, check the error type instead.

Before

```pony
if err.message() == "Request did not complete within 60 seconds" then
  env.err.print("Timed out")
end
```

After

```pony
if err is RequestTimedOut then
  env.err.print("Timed out")
end
```

## Download release assets to a file

Use `DownloadReleaseAsset` or `Asset.download` to write a release asset to a file without holding the whole file in memory. Pass an empty, writable file at position zero with no queued writes. Give the downloader exclusive access to the file. It closes the file before the promise resolves.

```pony
let file = recover iso File(path) end
asset.download(consume file).next[None]({(result: DownloadResult) =>
  match result
  | let bytes: USize => env.out.print(bytes.string() + " bytes")
  | let e: (RequestError | DownloadWriteFailed) => env.err.print(e.message())
  end
})
```

Use a new file in a private directory. The path needs `FileStat` and `FileSeek` capabilities. Discard the file on failure. On success, check the byte count and verify the checksum before using the file.

The downloader accepts up to 2 GiB and has a 300-second deadline. It sends the bearer token only on the first request. It follows redirects on the same origin and to GitHub’s HTTPS download host, `release-assets.githubusercontent.com`. After a redirect, the downloader omits error bodies so they cannot expose signed URLs.

The `request` package provides `BinaryRequester.get` for downloads from trusted API URLs.

## Inspect GitHub Actions artifacts

Use `GetRepositoryWorkflowArtifacts` or `repo.get_workflow_artifacts()` to find artifacts across workflow runs. For one run, use `GetWorkflowRunArtifacts` or `run.get_artifacts()`. Pass `where artifact_name = "build"` to list only artifacts named `build`.

Fetch metadata by ID with `GetWorkflowArtifact` or `repo.get_workflow_artifact(id)`. Each `WorkflowArtifact` includes the size in bytes and expiration status. GitHub can also return the digest and the ID of the run that produced the artifact.

## Find GitHub Actions workflows and their runs

Use `GetRepositoryWorkflows` or `Repository.get_workflows` to list workflows and check which ones are active. Use `GetWorkflow` or `Repository.get_workflow` to look up a workflow by file name or decimal ID string.

`GetWorkflowRuns` and `Workflow.get_runs` list runs for one workflow. You can filter by branch, event and head commit SHA.

```pony
GetWorkflowRuns(
  "ponylang", "github_rest_api", "pr.yml", creds where event = "pull_request")
```

## Add and remove issue assignees

You can change individual assignments on an issue or pull request without replacing the other assignees. Use `AddIssueAssignees` or `RemoveIssueAssignees`, or call `add_assignees` or `remove_assignees` on an `Issue`.

```pony
issue.add_assignees(["octocat"])
```

Check `assignees` on the returned `Issue` to see who is assigned. An empty array means no assignments. `None` means GitHub omitted the list or returned `null`. A malformed list or user now causes `ConversionFailed` for the issue or the page that contains it. Check the issue before you retry a write.

## Read Git references and their target SHAs

Use `GetGitReference` or `Repository.get_git_reference` to look up a branch or tag. Use `GetMatchingGitReferences` or `Repository.get_matching_git_references` to list references that share a prefix.

```pony
GetGitReference("ponylang", "github_rest_api", "tags/0.16.0", creds)
```

Omit `refs/` from the name you pass. Each `GitReference` includes the full name, the object type and the object SHA. An annotated tag points to a tag object, which has its own SHA.

## Create, update and delete Git references

Use `CreateGitReference`, `UpdateGitReference` and `DeleteGitReference` to manage branches and tags. The corresponding `Repository` methods are `create_git_reference`, `update_git_reference` and `delete_git_reference`.

```pony
repository.create_git_reference("heads/topic", sha)
```

Omit `refs/` from the name. Updates require a fast-forward by default. Setting `force` to `true` can discard work. Deletion does not check the current SHA. Check the reference before you retry a failed request.

## Read repository files, directories and READMEs

Use `GetRepositoryContent` or `Repository.get_content` to read a path at a branch, tag or commit. Pass `""` for the root directory. Use `GetRepositoryReadme` or `Repository.get_readme` for the preferred README.

```pony
repo.get_content("examples/README.md", "main")
repo.get_readme()
```

GitHub can return a file, an array of directory entries, a symlink or a submodule. Check `RepositoryFile.encoding` before decoding `content`. For `GetRepositoryContent` and `Repository.get_content`, GitHub supports full file content up to 1 MB and lists up to 1,000 entries per directory.

## Rerun or cancel GitHub Actions workflow runs

Use `RerunWorkflowRun`, `RerunFailedWorkflowJobs` or `CancelWorkflowRun` with a run ID. On a `WorkflowRun`, use `rerun`, `rerun_failed_jobs` or `cancel`.

A `WorkflowRun` retains its credentials. Code that receives the object can use those credentials to request a rerun or cancel the entire run. Use read-only credentials when sharing runs for inspection. The write methods act on the run at `url`, even if a new attempt has started.

```pony
run.rerun_failed_jobs()
```

This call reruns failed jobs and their dependent jobs. Both rerun operations accept `enable_debug_logging`. It defaults to `false`. `WorkflowRunRequestAccepted` means GitHub accepted the request. Fetch the run to check the outcome before you retry.

## Update a pull request branch from its base

Use `UpdatePullRequestBranch` or `PullRequest.update_branch` to ask GitHub to merge the latest base branch changes into the pull request branch.

```pony
pr.update_branch(reviewed_sha)
```

Pass the head SHA you reviewed to reject a changed head. If you omit it, GitHub uses the current head. A `PullRequestBranchUpdate` means GitHub accepted the request. Check the branch to see whether the update finished.

## Lock and unlock issue conversations

Use `LockIssue` or `Issue.lock` to lock an issue or pull request conversation. You can supply a reason or omit it.

```pony
issue.lock(LockResolved)
```

Use `UnlockIssue` or `Issue.unlock` to allow comments again. Both operations return a promise that resolves to `Deleted` on success. The issue stays in place.

## Read annotated Git tags

Use `GetGitTag` or `Repository.get_git_tag` to read the message, tagger, date, immediate target and GitHub’s signature verification report for an annotated tag.

Here `item` is the `GitReference` from a successful `GetGitReference` call. A lightweight tag has no tag object. The SHA in `Tag.commit_sha` identifies a commit.

```pony
if item.object_type == "tag" then
  repo.get_git_tag(item.object_sha)
end
```

## List repository contributors

Use `GetRepositoryContributors` or `Repository.get_contributors` to list contributors in descending order of commit count. GitHub can return data that is a few hours old.

```pony
repo.get_contributors(where include_anonymous = true)
```

Anonymous entries can include an author name and email address. Omit `include_anonymous` to request the default list. An empty repository gives an empty page.

## Create annotated Git tag objects

Use `CreateGitTag` or `Repository.create_git_tag` to create a tag object. By default, pass the SHA of a commit. You can also tag a tree or blob and supply a `GitTagger`.

```pony
repo.create_git_tag("v1", "First version", commit_sha)
```

To publish the tag, pass `"tags/v1"` and the returned `GitTag.sha` to `Repository.create_git_reference`. For a lightweight tag, create the reference directly with the commit SHA.

## List paths in a Git tree

You can now list paths by tree SHA or reference name with `GetGitTree` or `Repository.get_git_tree`. By default you get one directory level. Pass `true` to include descendants.

```pony
GetGitTree("ponylang", "ponyc", "main", creds, true)
repo.get_git_tree("main", true)
```

Both calls return a promise for a `GitTree` or a `RequestError`. Check `truncated` before you use the listing. If GitHub cuts it short, fetch one level at a time with the SHA of each directory entry.

## Read a Git blob by SHA

You can now read the exact version of a file you found in a directory listing even if the branch moves. Pass the blob SHA to `GetGitBlob` or `Repository.get_git_blob`.

```pony
GetGitBlob("ponylang", "ponyc", blob_sha, creds)
repo.get_git_blob(blob_sha)
```

Both calls return a promise for a `GitBlob` or a `RequestError`. Check `encoding` before decoding `content`. The 10 MiB response limit includes the Base64 and JSON overhead.

## Preview release notes

You can now ask GitHub for a proposed release name and Markdown body before you create a release. GitHub does not save the notes. A fine-grained token needs write access to Contents.

```pony
GenerateReleaseNotes("owner", "repo", "v2", creds where previous_tag_name = "v1")
repo.generate_release_notes("v2" where previous_tag_name = "v1")
```

Both calls return a promise for `GeneratedReleaseNotes` or a `RequestError`. For a new tag, supply a branch or commit SHA in `target_commitish`.

## Delete a workflow artifact

You can now permanently delete an individual GitHub Actions artifact. Check its name and run before you use its ID. Choose one of these calls.

```pony
DeleteWorkflowArtifact("owner", "repo", artifact.id, creds)
repo.delete_workflow_artifact(artifact.id)
```

Both calls return a promise for `Deleted` or a `RequestError`. A fine-grained token needs write access to Actions.

## List check run annotations

You can now read the diagnostics that a check run reports. Pass a check run ID from `GetCommitCheckRuns`.

```pony
GetCheckRunAnnotations("owner", "repo", check.id, creds)
repo.get_check_run_annotations(check.id)
```

Both calls return a promise for a page of `CheckRunAnnotation` values or a `RequestError`. Use `next_page()` to read more annotations.

## Rerun a workflow job

You can now rerun a single GitHub Actions job and its dependent jobs. Pass the job ID from `GetWorkflowRunJobs`. A rerun can repeat side effects. Use only one of these calls.

```pony
RerunWorkflowJob("owner", "repo", job.id, creds)
```

If you already have a `Repository`, use its method instead.

```pony
repo.rerun_workflow_job(job.id)
```

Both calls return a promise for `WorkflowRunRequestAccepted` or a `RequestError`. Check the run for the result. To include runner and step diagnostics, set `enable_debug_logging` to `true`.

## List jobs for a workflow run attempt

You can now inspect the jobs from a specific attempt after a workflow rerun. Pass the run ID and the attempt number. The first attempt is 1.

```pony
GetWorkflowRunAttemptJobs("owner", "repo", run.id, 1, creds)
run.get_attempt_jobs(1)
```

Both calls return a promise for a page of `WorkflowJob` values or a `RequestError`. Use `next_page()` for more jobs.

## Update a pull request review summary

You can now correct the summary of an existing review. Choose either call.

```pony
UpdatePullRequestReview("owner", "repo", number, review.id, "Revised summary", creds)
review.update("Revised summary")
```

Both calls return a promise for the updated `PullRequestReview` or a `RequestError`. The original object and inline comments stay unchanged. Check GitHub before retrying a failed write.

## Fetch a workflow run attempt

You can now check an earlier result after a workflow rerun. Pass the run ID and the attempt number. The first attempt is 1.

```pony
GetWorkflowRunAttempt("owner", "repo", run.id, 1, creds)
run.get_attempt(1)
```

Both calls return a promise for a `WorkflowRunAttempt` or a `RequestError`. Read `status` and `conclusion` for the result. Call `get_jobs()` on the attempt to list its jobs, even after another rerun. For jobs across all attempts, call `GetWorkflowRunJobs` with `AllWorkflowJobs`.

## Delete a pending pull request review

You can now discard a review before you submit it. Use either call.

```pony
DeletePendingPullRequestReview("owner", "repo", number, review.id, creds)
review.delete()
```

Both calls return a promise for the deleted `PullRequestReview` or a `RequestError`. GitHub checks whether the review is still pending. Check GitHub before retrying a failed deletion.

## Enable and disable GitHub Actions workflows

You can now disable a workflow during maintenance. Check `Workflow.state` first. If the workflow is active, pass its file name or decimal ID as a string to `DisableWorkflow`.

```pony
DisableWorkflow("owner", "repo", "pr.yml", creds)
```

The `Deleted` result means GitHub returned 204. The workflow stays in place. After maintenance, call `EnableWorkflow` with the same arguments only if you disabled the workflow for this maintenance.

If you already have a `Workflow`, use `workflow.disable()` or `workflow.enable()`. Fetch the workflow again to see its current state.

Code that receives a `Workflow` can now use its credentials to enable or disable the workflow. Use read-only credentials when you share a workflow for inspection.

## Dismiss a pull request review

You can now dismiss a submitted review and explain why it no longer applies. Dismissal can change whether the pull request can merge.

```pony
DismissPullRequestReview(
  "owner", "repo", 7, 401, "The latest commit fixes the issue.", creds)
```

If you already have a `PullRequestReview`, call `review.dismiss(message)`. Both forms return the review from GitHub on success. The original object stays unchanged.

`PullRequestReview` stores the credentials you supply. Code that receives the review can now use those credentials to dismiss it. Use read-only credentials when you share a review for inspection.

## Update a repository file

You can now replace an existing file in one commit. Read the file on the target branch with `GetRepositoryContent`. Pass the current blob SHA from `RepositoryFile.sha` and the complete new file as raw bytes. `UpdateRepositoryFile` encodes the bytes as Base64.

```pony
UpdateRepositoryFile(
  "owner", "repo", "VERSION", file.sha, "Bump the version",
  "1.2.3\n".array(), creds, "release")
```

If you already have a `Repository`, call `repo.update_file(path, sha, message, data, branch)`. Both forms use the default branch if you omit `branch`. On success, `RepositoryFileUpdate` gives you the path, new blob SHA and commit SHA.

Code that receives a `Repository` can now use the stored credentials to update files. Use read-only credentials when you share a repository for inspection.

## Create a repository file

You can now create a file in one commit. Pass a new path, a commit message and the raw bytes. `CreateRepositoryFile` encodes the bytes as Base64.

```pony
CreateRepositoryFile(
  "owner", "repo", "VERSION", "Set the initial version",
  "1.0.0\n".array(), creds, "release")
```

If you already have a `Repository`, call `repo.create_file(path, message, data, branch)`. Both forms use the default branch if you omit `branch`. On success, `RepositoryFileUpdate` gives you the path, blob SHA and commit SHA. Use `UpdateRepositoryFile` with the current blob SHA to replace an existing file.

Code that receives a `Repository` can now use the stored credentials to create files. Use read-only credentials when you share a repository for inspection.

For requests that return JSON, `JSONRequester.put_created` expects HTTP 201. The existing `put` and `put_accepted` constructors still expect 200 and 202 respectively.

## Delete a repository file

You can now delete a file in one commit. Read the file on the target branch with `GetRepositoryContent`. Pass its current blob SHA from `RepositoryFile.sha`.

```pony
DeleteRepositoryFile(
  "owner", "repo", "old.txt", file.sha, "Remove the old list",
  creds, "cleanup")
```

If you already have a `Repository`, call `repo.delete_file(path, sha, message, branch)`. Both forms use the default branch if you omit `branch`. On success, `RepositoryFileDeletion.commit_sha` identifies the commit that deleted the file.

Code that receives a `Repository` can now use the stored credentials to delete files. Use read-only credentials when you share a repository for inspection.

## List GitHub Actions caches

You can now find the largest caches in a repository or check the last access time of each cache. Use `GetRepositoryActionsCaches` or `Repository.get_actions_caches`. For example, to list the largest caches on `main` first, use

```pony
GetRepositoryActionsCaches(
  "owner", "repo", creds
  where git_ref = "refs/heads/main", sort = SortBySizeInBytes)
```

Each `ActionsCache` includes its ID, full Git ref, key, version, size in bytes, creation time and last access time. Pass a key prefix with `key` to narrow the list. Use `next_page` to fetch more results.

## Delete a GitHub Actions cache

Several caches can share a key. You can now remove one of them by ID. List the caches with `GetRepositoryActionsCaches` and check the key, Git ref and version of the entry you want to remove.

```pony
DeleteActionsCache("owner", "repo", cache.id, creds)
```

If you already have a `Repository`, call `repo.delete_actions_cache(cache.id)`. Both calls return a promise that resolves to `Deleted` on success or a request error on failure. If the outcome is uncertain, list the caches again before you retry.

Code that receives a `Repository` can now use the stored credentials to delete caches. Use read-only credentials when you share a repository for inspection.

## List repository topics

You can now check which topics describe a repository. Call `GetRepositoryTopics("ponylang", "ponyc", creds)` or `repo.get_topics()` if you already have a `Repository`.

Both calls return a promise. On success, you get a `PaginatedList[String]`. Its `results` array holds the topic names in the order GitHub returned them. Use `next_page()` to fetch more names.

## Set repository topics

You can now replace the topics on a repository. Call `SetRepositoryTopics(owner, repo_name, names, creds)` or `repository.set_topics(names)`. Pass every topic you want to keep. An empty array clears all topics.

GitHub saves the names in lowercase. On success, the promise gives you the names GitHub returned. Check the topics before you retry a failed request. GitHub can accept the change even if the client cannot read the response.

## List repository collaborators

You can now check who has access to a repository with `GetRepositoryCollaborators(owner, repo, creds)` or `repository.get_collaborators()`. Each `Collaborator` has a `user` and a `role_name`. The role name gives the highest role across all grants. GitHub does not identify the source of the grant. The optional `permissions` object describes the base role.

Use `where affiliation = OutsideCollaborators` to list outside collaborators on an organization repository. Use `where permission = AdminPermission` to filter by admin access. Call `next_page()` for more results.

## Get repository permission for a user

You can now check one account's access without listing all collaborators. Call `GetRepositoryPermission(owner, repo, username, creds)` or `repository.get_permission(username)`.

The result gives you both the base `permission` and the highest `role_name`. For example, an account with the triage role has the base permission `"read"`. Read access to a public repository does not imply membership in its collaborator list.

A 404 response gives `UnexpectedStatus`. A null `user` or a missing `user.role_name` gives `ConversionFailed`.

## Check repository collaborator status

You can now check whether GitHub lists an account as a collaborator. Call `CheckRepositoryCollaborator(owner, repo, username, creds)` or `repository.is_collaborator(username)`. On organization repositories, this includes access through teams and organization defaults.

A 204 response gives `true`. A 404 gives `false`. GitHub can also return 404 when the repository is missing or inaccessible. An account can read a public repository even if this check returns `false`. Use `GetRepositoryPermission` to check the account's access level.

## List check runs for a check suite

You can now list the checks in one suite with `GetCheckSuiteRuns(owner, repo, check_suite_id, creds)` or `repository.get_check_suite_runs(check_suite_id)`. If a `CheckRun` has a `check_suite_id`, use it to find other checks in the same suite.

Filter by name or status. GitHub returns the latest runs by default. Pass `where filter = AllCheckRuns` to include earlier runs. Use `next_page` to fetch more checks.

## List check suites for a commit

You can now list the check suites for a commit, branch or tag with `GetCommitCheckSuites(owner, repo, git_ref, creds)`. If you have a `Commit` or `CommitSummary`, call `get_check_suites()` on it. Pass a `CheckSuite` ID to `GetCheckSuiteRuns` to inspect the runs in that suite.

Use `app_id` to select a GitHub App. GitHub can return no suites for `check_name` even when a run has that name. Use `GetCommitCheckRuns` to find runs by name.

## Get a check suite by ID

You can now refresh one check suite with `GetCheckSuite(owner, repo, check_suite_id, creds)` or `repository.get_check_suite(check_suite_id)`. Use the ID from `CheckSuite.id` or `CheckRun.check_suite_id`. The latter can be `None`.

Read `status` and `conclusion` on the returned `CheckSuite`. Pass its ID to `GetCheckSuiteRuns` to inspect the individual runs.

## List sub-issues

You can now list the direct sub-issues of an issue with `GetSubIssues(owner, repo, number, creds)` or `issue.get_sub_issues()`. Pass the parent issue number to `GetSubIssues`. Use `next_page` to fetch more results.

A sub-issue can belong to a different repository. Use each returned issue's `repository_url` and `number` together to identify it. To go one level deeper, call `get_sub_issues()` on that issue.

## Get the parent of an issue

You can now fetch the parent of a sub-issue with `GetParentIssue(owner, repo, number, creds)` or `issue.get_parent_issue()`. Use the sub-issue number for `number`. The parent can belong to another repository.

GitHub can return 404 when the issue has no parent or when the issue itself is missing. In both cases you get `UnexpectedStatus` with the response body.

## List issues that block an issue

You can now list the issues that block an issue with `GetIssueBlockers(owner, repo, number, creds)` or `issue.get_blockers()`. Pass the blocked issue number to `GetIssueBlockers`. Use `next_page` to fetch more blockers.

A blocker can belong to another repository. Use each blocker's `repository_url` and `number` together to identify it.

## List issues blocked by an issue

You can now list the issues that an issue blocks with `GetBlockedIssues(owner, repo, number, creds)` or `issue.get_blocked_issues()`. Pass the blocking issue number to `GetBlockedIssues`. Use `next_page` to fetch more results.

If issue A blocks only issue B, call `get_blocked_issues()` on A. On success, the promise resolves to a page that includes B. To find A from B, call `get_blockers()` on B.

## List repository languages

You can now use `GetRepositoryLanguages(owner, repo, creds)` or `repo.get_languages()` to see how much code a repository contains in each language. On success, the promise resolves to an array of language names paired with byte counts. The pairs can appear in any order.

## Get the license file for a repository

You can now fetch the license file and GitHub's classification together with `GetRepositoryLicense(owner, repo_name, creds)` or `repository.get_license()`. Pass `git_ref` to select a branch, tag or commit. Both calls use the default branch if you omit it.

On success, the promise resolves to a `RepositoryLicense`. Check `file.encoding` before decoding `file.content`. The `license` field contains the metadata. A missing or null `license` object gives `ConversionFailed`.

## Get a Git commit object

You can now read a commit's root tree SHA and parent SHAs with `GetGitCommit(owner, repo, commit_sha, creds)` or `repository.get_git_commit(commit_sha)`. On success, the promise resolves to a `GitCommitObject`.

Pass `tree_sha` to `GetGitTree` to list the root directory. To follow the first parent, use the first entry in `parent_shas`. Check the array size first. A root commit has no parents.

## Create a Git blob

You can now store file contents without creating a commit or changing a branch. Pass raw bytes to `CreateGitBlob(owner, repo, data, creds)` or `repository.create_git_blob(data)`. Both calls encode the bytes as Base64.

On success, the promise resolves to a `GitBlobSummary` with the blob SHA and API URL. Use a token with write access to Contents. Repository readers may see the contents even if you never commit the blob.

## Create a Git tree

You can now combine file changes in one tree with `CreateGitTree(owner, repo, changes, creds)` or `repository.create_git_tree(changes)`. Pass an array of `GitTreeChange` values. Use `GitTreeContent` for text, `GitTreeObject` for an existing SHA and `GitTreeDelete` for a removal.

Pass the current commit's `tree_sha` as `base_tree` to keep other paths. If you omit it, the tree contains only the supplied entries. A commit that uses that tree deletes any paths from its parent that the new tree omits.

On success, the promise resolves to a `GitTree`. Creating a tree makes no commit and leaves branches unchanged.

## Create a Git commit

You can now create a commit without moving a branch. Call `CreateGitCommit(owner, repo, message, tree_sha, parent_shas, creds)` or `repository.create_git_commit(message, tree_sha, parent_shas)`. Pass one parent SHA for an ordinary commit, an empty array for a root commit or multiple SHAs in order for a merge. The tree supplies the complete snapshot.

On success, the promise resolves to a `GitCommitObject`. You can supply an author and a committer with `GitCommitIdentity` and pass a detached PGP signature. The result omits GitHub's verification report.

## Expose the issue ID

`issue.id` is the numeric issue ID. To add a sub-issue, put the parent's `number` in the URL and the child's `id` in the `sub_issue_id` field of the request body. Continue to use `issue.number` to look up an issue in its repository.

If you construct an `Issue` yourself, pass the ID before the number. Both arguments have type `I64`. You can name them to make the order clear.

Before

```pony
let issue = Issue(
  creds, url, repository_url, labels_url, comments_url, events_url,
  html_url, number, title, user, labels, state, body)
```

After

```pony
let issue = Issue(
  creds, url, repository_url, labels_url, comments_url, events_url,
  html_url where id' = id, number' = number, title' = title,
  user' = user, labels' = labels, state' = state, body' = body)
```

If you supply JSON to `IssueJSONConverter`, include an integer `id` in each issue object. A missing or malformed ID causes conversion to fail.

## Add and remove sub-issues

Use `AddSubIssue` or `parent.add_sub_issue` to attach an existing child issue. Pass the child's numeric `id`. The two repositories must have the same owner. Set `replace_parent` to true only if you intend to move the child from another parent.

```pony
let pending = AddSubIssue(owner, repo, parent.number, child.id, creds)
```

To detach the child, use `RemoveSubIssue` or `parent.remove_sub_issue`. Both issues remain.

```pony
let pending = parent.remove_sub_issue(child.id)
```

Both operations require Issues write permission. Each returns a promise that resolves to the `Issue` in GitHub's response or a request error. Check the parent's sub-issues before retrying a write that may have succeeded.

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

## Reprioritize a sub-issue

Use `ReprioritizeSubIssue` to move one child before or after another. Pass the parent's issue number and the numeric IDs of the two children.

```pony
let pending = ReprioritizeSubIssue(
  owner, repo, parent.number, child.id, BeforeSubIssue(sibling.id), creds)
```

If you have the parent issue, you can make the same move with `parent.reprioritize_sub_issue`.

```pony
let pending = parent.reprioritize_sub_issue(child.id, BeforeSubIssue(sibling.id))
```

To move the child after its sibling, use `AfterSubIssue(sibling.id)` in either call.

Use a token with Issues write permission. Both calls return a promise that resolves to the `Issue` in GitHub's response or a request error. Check the order on GitHub before retrying a write that may have succeeded.

## List issue field values

Use `GetIssueFieldValues` to read the fields assigned to an issue. For a single-select field such as Priority, `value` holds the option ID. Use `single_select_option` to read the option name.

```pony
let pending = GetIssueFieldValues(owner, repo, number, creds)
```

If you already have the issue, you can make the same request with its `get_field_values` method.

```pony
let pending = issue.get_field_values()
```

Both calls return a promise that resolves to a page of `IssueFieldValue` objects or a request error. Use `next_page` to follow any additional pages.

A null `value` causes `ConversionFailed` for the whole page.

## List organization issue fields

Use `GetOrganizationIssueFields` to find the ID and available choices for an issue field such as Priority, even if no issue has a value yet.

```pony
let pending = GetOrganizationIssueFields("ponylang", creds)
```

If you have a `GitHub` object, use its `get_org_issue_fields` method.

```pony
let pending = github.get_org_issue_fields("ponylang")
```

Both calls return a promise for an array of `OrganizationIssueField` objects or a request error. If the field list or an options array contains a `null` entry, the promise resolves to `ConversionFailed`. A fine-grained token needs read access to Issue Fields for the organization. A classic token needs `read:org`.

## Update one issue field

Use `UpdateIssueFieldValue` to set one field without replacing the other assignments. For example, to set Priority to High, pass the numeric field ID and the option name. You can look up both with `GetOrganizationIssueFields`.

```pony
let pending = UpdateIssueFieldValue(owner, repo, number, priority_id, "High", creds)
```

If you have the issue, use its `update_field_value` method.

```pony
let pending = issue.update_field_value(priority_id, "High")
```

Both calls return a promise for the current array of `IssueFieldValue` objects or a request error. Check the issue before retrying a failed call. GitHub can apply the change even if the response fails to convert.

## Delete one issue field value

Use `DeleteIssueFieldValue` to clear one field on an issue. The other assignments and the field definition remain. Pass the numeric field ID from `IssueFieldValue.issue_field_id`.

```pony
let pending = DeleteIssueFieldValue(
  owner,
  repo
  where number = number,
  field_id = field_id,
  creds = creds)
```

If you have the issue, use its `delete_field_value` method.

```pony
let pending = issue.delete_field_value(field_id)
```

Both calls return a promise for `Deleted` or a request error. GitHub returns 404 if the field has no value on this issue. The promise then resolves to `UnexpectedStatus`. Check the current value before retrying a failed request. A retry can delete a newer assignment.

## List events for an issue

You can now see who changed an issue or pull request and when. For example, you can check when a bot added or removed a label.

```pony
// With a repository and issue number
GetIssueEvents("ponylang", "github_rest_api", 363, creds)

// With an Issue for the same pull request
issue.get_events()
```

Each page contains `IssueEvent` values. Follow `next_page` to read the rest of the history.

## List issue events for a repository

You can now track activity across a repository's issues and pull requests in one request per page.

```pony
// With an owner and repository name
GetRepositoryIssueEvents("ponylang", "github_rest_api", creds)

// With a Repository for the same project
repo.get_issue_events()
```

Check `IssueEvent.issue` for the affected issue or pull request. You get `None` if GitHub omits the issue or returns null.

Previously, `IssueEventJSONConverter` ignored `issue`. If an event contains a malformed issue, `GetIssueEvents` and `GetRepositoryIssueEvents` now return `ConversionFailed` for the whole page. If you build JSON by hand, omit `issue` or supply a valid issue instead of a placeholder object.

