## Get the license file for a repository

You can now fetch the license file and GitHub's classification together with `GetRepositoryLicense(owner, repo_name, creds)` or `repository.get_license()`. Pass `git_ref` to select a branch, tag or commit. Both calls use the default branch if you omit it.

On success, the promise resolves to a `RepositoryLicense`. Check `file.encoding` before decoding `file.content`. The `license` field contains the metadata. A missing or null `license` object gives `ConversionFailed`.
