## Read Git references and their target SHAs

Use `GetGitReference` or `Repository.get_git_reference` to look up a branch or tag. Use `GetMatchingGitReferences` or `Repository.get_matching_git_references` to list references that share a prefix.

```pony
GetGitReference("ponylang", "github_rest_api", "tags/0.16.0", creds)
```

Omit `refs/` from the name you pass. Each `GitReference` includes the full name, the object type and the object SHA. An annotated tag points to a tag object, which has its own SHA.
