## Look up GitHub users by login, account ID, or token

You can now fetch a `User` directly. Use the account ID to find a user after a login change. For the authenticated lookup, use credentials that include a user token, such as a personal access token.

```pony
let github = GitHub(creds)
github.get_user("octocat")
github.get_user_by_id(583231)
github.get_authenticated_user()
```

The corresponding operations are `GetUser`, `GetUserByID`, and `GetAuthenticatedUser`. Each returns a promise for a `User` or a `RequestError`.

## List followers and followed accounts

You can list the accounts that follow a user and the accounts that user follows. If you already have a `User`, call `get_followers()` or `get_following()` on it. Each lookup returns a promise for a `PaginatedList[User]` or a `RequestError`. Use `next_page()` to fetch the next page.

```pony
GetUserFollowers("octocat", creds)
GetUserFollowing("octocat", creds)
```

With a user token, you can fetch your own lists without looking up your login first.

```pony
let github = GitHub(creds)
github.get_authenticated_user_followers()
github.get_authenticated_user_following()
```

