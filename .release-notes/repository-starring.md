## Star repositories and list starred repositories

You can now star and unstar repositories or check whether the authenticated user has starred a repository with `StarRepository`, `UnstarRepository`, and `CheckRepositoryStar`, or with `Repository.star()`, `Repository.unstar()`, and `Repository.is_starred()`. Starring and unstarring return a promise that resolves to `Deleted` on HTTP 204; checking star status returns a promise that resolves to `true` on HTTP 204 and `false` on HTTP 404.

```pony
StarRepository("ponylang", "github_rest_api", creds)
UnstarRepository("ponylang", "github_rest_api", creds)
CheckRepositoryStar("ponylang", "github_rest_api", creds)

repo.star()
repo.unstar()
repo.is_starred()
```

You can also list starred repositories as a paginated list for the authenticated user with `GetAuthenticatedUserStarredRepositories` or `GitHub.get_authenticated_user_starred_repos()`, and for any user with `GetUserStarredRepositories` or `User.get_starred_repos()`. All four accept an optional `PerPage` page size.

```pony
GetAuthenticatedUserStarredRepositories(creds)
github.get_authenticated_user_starred_repos()

GetUserStarredRepositories("octocat", creds)
user.get_starred_repos()
```
