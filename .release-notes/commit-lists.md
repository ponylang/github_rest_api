## List repository and pull request commits

We've added operations and model methods for listing commits in a repository and commits on a pull request, returning paginated lists of `CommitSummary` values.

Commit list endpoints do not return per-commit changed files, so `CommitSummary` exposes `sha`, `git_commit`, `url`, `html_url`, and `comments_url`, along with `get_commit` to fetch the full `Commit` (including paginated `files`) and `get_pull_requests` to list pull requests associated with the commit.

```pony
use "github_rest_api"
use req = "github_rest_api/request"

// Functional style
GetRepositoryCommits(
  "ponylang", "github_rest_api", creds where sha = "main", path = "Makefile")
GetPullRequestCommits("ponylang", "github_rest_api", 274, creds)

// OO style
repo.get_commits(where author = "SeanTAllen")
pr.get_commits()
summary.get_commit()
summary.get_pull_requests()
```
