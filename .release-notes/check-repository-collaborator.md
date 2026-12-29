## Check repository collaborator status

You can now check whether GitHub lists an account as a collaborator. Call `CheckRepositoryCollaborator(owner, repo, username, creds)` or `repository.is_collaborator(username)`. On organization repositories, this includes access through teams and organization defaults.

A 204 response gives `true`. A 404 gives `false`. GitHub can also return 404 when the repository is missing or inaccessible. An account can read a public repository even if this check returns `false`. Use `GetRepositoryPermission` to check the account's access level.
