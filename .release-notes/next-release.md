## Look up GitHub users by login, account ID, or token

You can now fetch a `User` directly. Use the account ID to find a user after a login change. For the authenticated lookup, use credentials that include a user token, such as a personal access token.

```pony
let github = GitHub(creds)
github.get_user("octocat")
github.get_user_by_id(583231)
github.get_authenticated_user()
```

The corresponding operations are `GetUser`, `GetUserByID`, and `GetAuthenticatedUser`. Each returns a promise for a `User` or a `RequestError`.

