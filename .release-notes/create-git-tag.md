## Create annotated Git tag objects

Use `CreateGitTag` or `Repository.create_git_tag` to create a tag object. By default, pass the SHA of a commit. You can also tag a tree or blob and supply a `GitTagger`.

```pony
repo.create_git_tag("v1", "First version", commit_sha)
```

To publish the tag, pass `"tags/v1"` and the returned `GitTag.sha` to `Repository.create_git_reference`. For a lightweight tag, create the reference directly with the commit SHA.
