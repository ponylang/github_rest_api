## Get repository permission for a user

You can now check one account's access without listing all collaborators. Call `GetRepositoryPermission(owner, repo, username, creds)` or `repository.get_permission(username)`.

The result gives you both the base `permission` and the highest `role_name`. For example, an account with the triage role has the base permission `"read"`. Read access to a public repository does not imply membership in its collaborator list.

A 404 response gives `UnexpectedStatus`. A null `user` or a missing `user.role_name` gives `ConversionFailed`.
