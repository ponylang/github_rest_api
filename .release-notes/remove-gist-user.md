## Remove Gist.user for GitHub REST API 2026-03-10

In GitHub REST API version `2026-03-10`, gist list responses no longer include the `user` field, and single-gist responses include `user` as a string or `null` rather than a `User` object. Because every request now sends `X-GitHub-Api-Version: 2026-03-10`, we removed `user` from `Gist` and `user'` from `Gist.create`.

Replace any reads of `Gist.user` with `Gist.owner`. If you call `Gist.create` directly, remove the `user'` argument. `GistComment.user` and `GistCommit.user` are unchanged.

Before:

```pony
match gist.user
| let u: User => env.out.print("Owner: " + u.login)
end
```

After:

```pony
match gist.owner
| let u: User => env.out.print("Owner: " + u.login)
end
```

Before (`Gist.create` call):

```pony
owner' = owner,
user' = None,
files' = files,
```

After (`Gist.create` call):

```pony
owner' = owner,
files' = files,
```
