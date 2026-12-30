## List repository languages

You can now use `GetRepositoryLanguages(owner, repo, creds)` or `repo.get_languages()` to see how much code a repository contains in each language. On success, the promise resolves to an array of language names paired with byte counts. The pairs can appear in any order.
