## List user repositories, forks, and assignees

You can now list public repositories for a user with `GetUserRepositories` or `User.get_repos()`, and list repositories visible to the authenticated user with `GetAuthenticatedUserRepositories` or `GitHub.get_authenticated_user_repos()`. All of these listing operations, along with `GetOrganizationRepositories` and `GitHub.get_org_repos()`, accept an optional `PerPage` page size.

```pony
GetUserRepositories("octocat", creds)
user.get_repos()

GetAuthenticatedUserRepositories(creds)
github.get_authenticated_user_repos()
```

You can now list forks of a repository with `GetRepositoryForks` or `Repository.get_forks()`.

```pony
GetRepositoryForks(owner, repo, creds)
repository.get_forks()
```

You can also list users who can be assigned to issues in a repository with `GetRepositoryAssignees` or `Repository.get_assignees()`, and check whether a specific user is assignable with `CheckRepositoryAssignee` or `Repository.can_assign()`.

```pony
GetRepositoryAssignees(owner, repo, creds)
repository.get_assignees()

CheckRepositoryAssignee(owner, repo, "octocat", creds)
repository.can_assign("octocat")
```

Boolean status checks (`CheckGistStar`, `Gist.is_starred()`, `CheckRepositoryAssignee`, `Repository.can_assign()`, and `request.CheckRequester`) now follow up to 5 same-origin HTTP 301, 302, 307, or 308 redirects, matching the other request actors. Cross-origin, invalid, or excess redirects now fail with `RedirectRefused` instead of treating every 3xx response as `UnexpectedStatus`.
