## Get a Git commit object

You can now read a commit's root tree SHA and parent SHAs with `GetGitCommit(owner, repo, commit_sha, creds)` or `repository.get_git_commit(commit_sha)`. On success, the promise resolves to a `GitCommitObject`.

Pass `tree_sha` to `GetGitTree` to list the root directory. To follow the first parent, use the first entry in `parent_shas`. Check the array size first. A root commit has no parents.
