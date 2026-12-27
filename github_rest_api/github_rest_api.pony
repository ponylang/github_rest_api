"""
A Pony library for interacting with the GitHub REST API.

Start by creating a `GitHub` instance with your credentials, then use its
methods to fetch repositories, issues, gists, and other resources. Each
operation returns a `Promise` for its result or a `RequestError`. A release
asset download can also return `DownloadWriteFailed` for a file error.

```pony
use ct = "constrained_types"
use "github_rest_api"
use "github_rest_api/request"

match \exhaustive\ MakeGitHubToken("your-token-here")
| let token: GitHubToken =>
  let github = GitHub(Credentials(auth, token))
  github.get_repo("ponylang", "ponyc")
| let failure: ct.ValidationFailure =>
  for e in failure.errors().values() do env.err.print(e) end
end
```

Returned model objects provide convenience methods for related API calls —
for example, a `Repository` can create labels and releases, and an `Issue`
can create comments or lock and unlock its conversation.

Every request sends `X-GitHub-Api-Version: 2026-03-10`.
"""
