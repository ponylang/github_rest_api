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
