## Read annotated Git tags

Use `GetGitTag` or `Repository.get_git_tag` to read the message, tagger, date, immediate target and GitHub’s signature verification report for an annotated tag.

Here `item` is the `GitReference` from a successful `GetGitReference` call. A lightweight tag has no tag object. The SHA in `Tag.commit_sha` identifies a commit.

```pony
if item.object_type == "tag" then
  repo.get_git_tag(item.object_sha)
end
```
