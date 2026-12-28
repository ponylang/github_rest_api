## Preview release notes

You can now ask GitHub for a proposed release name and Markdown body before you create a release. GitHub does not save the notes. A fine-grained token needs write access to Contents.

```pony
GenerateReleaseNotes("owner", "repo", "v2", creds where previous_tag_name = "v1")
repo.generate_release_notes("v2" where previous_tag_name = "v1")
```

Both calls return a promise for `GeneratedReleaseNotes` or a `RequestError`. For a new tag, supply a branch or commit SHA in `target_commitish`.
