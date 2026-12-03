## Require a validated GitHubToken in Credentials

`Credentials` used to take the token as any `String` and put it in the `Authorization` header as is. A token read from a file or an environment variable can end with a newline, and the library sent that newline in the `Authorization` header. A token with `\r\n` in it ended the header line, so whatever followed went out as a separate header. An empty token sent `Authorization: Bearer ` with nothing after it.

Now `Credentials` takes a `GitHubToken`, which you build with `MakeGitHubToken`. `MakeGitHubToken` accepts one or more of `A-Z`, `a-z`, `0-9`, `-`, `.`, `_`, `~`, `+` and `/`, followed by zero or more `=`. That is the RFC 6750 `b64token` grammar, and every GitHub token format fits it. `MakeGitHubToken` returns a `ValidationFailure` for any other string, including an empty one, and the failure's message doesn't include the token. Remove a trailing newline before you call `MakeGitHubToken`. To make requests without a token, leave the token out of `Credentials`, as before.

The public `Credentials.token` field is now `(GitHubToken | None)`. For a `GitHubToken` named `t`, `t()` returns the token as a `String`.

Build the token with `MakeGitHubToken` before you build `Credentials`.

Before:

```pony
let creds = Credentials(TCPConnectAuth(env.root), token)
```

After:

```pony
use ct = "constrained_types"

match \exhaustive\ MakeGitHubToken(token)
| let t: GitHubToken =>
  let creds = Credentials(TCPConnectAuth(env.root), t)
| let f: ct.ValidationFailure =>
  for e in f.errors().values() do env.err.print(e) end
end
```

Read the token back with `t()`.

Before:

```pony
match creds.token
| let t: String => use_token(t)
end
```

After:

```pony
match creds.token
| let t: GitHubToken => use_token(t())
end
```
