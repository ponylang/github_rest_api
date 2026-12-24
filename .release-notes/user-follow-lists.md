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
