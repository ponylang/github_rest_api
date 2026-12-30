## Create a Git tree

You can now combine file changes in one tree with `CreateGitTree(owner, repo, changes, creds)` or `repository.create_git_tree(changes)`. Pass an array of `GitTreeChange` values. Use `GitTreeContent` for text, `GitTreeObject` for an existing SHA and `GitTreeDelete` for a removal.

Pass the current commit's `tree_sha` as `base_tree` to keep other paths. If you omit it, the tree contains only the supplied entries. A commit that uses that tree deletes any paths from its parent that the new tree omits.

On success, the promise resolves to a `GitTree`. Creating a tree makes no commit and leaves branches unchanged.
