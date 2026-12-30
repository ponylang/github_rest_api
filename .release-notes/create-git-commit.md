## Create a Git commit

You can now create a commit without moving a branch. Call `CreateGitCommit(owner, repo, message, tree_sha, parent_shas, creds)` or `repository.create_git_commit(message, tree_sha, parent_shas)`. Pass one parent SHA for an ordinary commit, an empty array for a root commit or multiple SHAs in order for a merge. The tree supplies the complete snapshot.

On success, the promise resolves to a `GitCommitObject`. You can supply an author and a committer with `GitCommitIdentity` and pass a detached PGP signature. The result omits GitHub's verification report.
