## List repository collaborators

You can now check who has access to a repository with `GetRepositoryCollaborators(owner, repo, creds)` or `repository.get_collaborators()`. Each `Collaborator` has a `user` and a `role_name`. The role name gives the highest role across all grants. GitHub does not identify the source of the grant. The optional `permissions` object describes the base role.

Use `where affiliation = OutsideCollaborators` to list outside collaborators on an organization repository. Use `where permission = AdminPermission` to filter by admin access. Call `next_page()` for more results.
