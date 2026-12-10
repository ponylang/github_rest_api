## Send the GitHub REST API version with every request

Every request now sends the header `X-GitHub-Api-Version: 2026-03-10`. That is the REST API version that the library's models are written for. Requests in earlier releases omitted this header and received GitHub's `2022-11-28` default. Callers that use `github_rest_api/request` actors directly or write custom `JSONConverter` implementations now receive `2026-03-10` responses. Check custom parsers against GitHub's `2026-03-10` breaking changes. When GitHub moves its default to a newer version, responses to this library keep the shape that its models parse.

## Move `LinkedJSONRequester` and `LinkedResultReceiver` to the `request` package

We moved `LinkedJSONRequester` and `LinkedResultReceiver` from the `github_rest_api` package to the `github_rest_api/request` package, next to the other request actors. A program that imports `github_rest_api/request` without an alias, as the README and the examples do, needs no change. A program that names either type through the `github_rest_api` package must name it through `github_rest_api/request` instead.

Before:

```pony
use gh = "github_rest_api"
use "json"

actor MyReceiver is gh.LinkedResultReceiver
  be success(json: JSONNav, link_header: String) => None
  be failure(status: U16, response_body: String, message: String) => None
```

After:

```pony
use req = "github_rest_api/request"
use "json"

actor MyReceiver is req.LinkedResultReceiver
  be success(json: JSONNav, link_header: String, creds: req.Credentials) => None
  be failure(err: req.RequestError) => None
```

The same change applies to calls: `gh.LinkedJSONRequester(creds, url, receiver)` becomes `req.LinkedJSONRequester(creds, url, receiver)`.
## Verify TLS certificates by default

Before this change, requests that did not set `Credentials.ssl_ctx` did not verify the server's TLS certificate or hostname on any platform except Windows. Anyone on the network path could read your bearer token and change the responses.

Now, when `Credentials.ssl_ctx` is not set, every request verifies the server's certificate chain and hostname. On Windows, the library trusts the Windows root store. On other platforms, it trusts the default certificate locations of your TLS library. The library never falls back to an unverified connection. Code that calls `SSLContextFactory` directly gets the same behavior.

Most users need no code change. If the default certificate locations hold certificate authorities that verify `api.github.com`, requests work as before.

If the default certificate locations hold no usable certificate authorities, every request fails with the error message `SSL handshake failed` after you upgrade. A minimal container without a CA certificate package is an example of such a host. To fix this, load a CA bundle into your own `SSLContext`, keep verification on, and pass the context as `Credentials.ssl_ctx`.

Before:

```pony
use "net"
use gh = "github_rest_api"
use req = "github_rest_api/request"

actor Main
  new create(env: Env) =>
    let creds = req.Credentials(TCPConnectAuth(env.root), "my-token")
    gh.GetRepository("ponylang", "ponyc", creds)
```

After:

```pony
use ct = "constrained_types"
use "files"
use "net"
use gh = "github_rest_api"
use req = "github_rest_api/request"

actor Main
  new create(env: Env) =>
    let token =
      match \exhaustive\ req.MakeGitHubToken("my-token")
      | let t: req.GitHubToken => t
      | let _: ct.ValidationFailure =>
        env.err.print("Invalid token")
        return
      end
    let ctx =
      try
        recover val
          SSLContext
            .> set_client_verify(true)
            .> set_authority(
              FilePath(FileAuth(env.root), "/path/to/ca-bundle.pem"))?
        end
      else
        env.err.print("Unable to load the CA bundle")
        return
      end
    let creds =
      req.Credentials(TCPConnectAuth(env.root), token where ssl_ctx' = ctx)
    gh.GetRepository("ponylang", "ponyc", creds)
```

As a last resort, you can call `set_client_verify(false)` on your context to turn verification off. Only do this if you accept that anyone on the network path can read your token and change the responses.

## Refuse redirects to a different origin

Before this change, when a GET request, or a request for a page of a paginated list or of search results, got a 301 or 307 response, the library sent a new request to the URL in the `Location` header. The new request carried the same credentials, including your bearer token, to whatever host that URL named.

Now the library follows a redirect only when the `Location` resolves to the same origin as the request: the same scheme, host, and port. The library does not follow a redirect to a different origin, and it does not send your token there. Instead, the request fails. The operation's promise gets a `RedirectRefused` error with the status of the redirect and the message `Refused redirect to a different origin: ` followed by the other origin, for example `https://example.com:443`.

GitHub's own redirects for the operations in this library stay on `api.github.com`, so you should see no change in normal use.

## Fix empty host, IPv6 literal, and empty path handling in request URLs

Before this change, for a URL with an empty host (such as `https:///repos/a/b`), a request actor opened a connection to loopback without TLS hostname verification. For an IPv6 literal URL (such as `https://[::1]:8443/repos/a/b`), a request actor passed the bracketed host to DNS and TLS, so the connection failed. For a URL with no path (such as `https://api.github.com`), a request actor sent a malformed HTTP/1.1 request line without a leading `/`.

Now every request actor rejects URLs with an empty host with `Unable to parse URL`. Every request actor strips brackets from IPv6 literal hosts before connecting. Every request actor normalizes an empty URL path to `/`.

## Load the default SSL context once per Credentials

Before this change, when `Credentials.ssl_ctx` was `None`, every request built a new default `SSLContext`, loading the system certificate authorities from disk or the Windows root store each time.

Now creating a `Credentials` with `ssl_ctx` set to `None` loads the default `SSLContext` once on the creating actor, using the system certificate authorities. Every request that uses the `Credentials` reuses that `SSLContext`, including requests made through models fetched with the `Credentials`. Later changes to the system certificate authorities do not affect an existing `Credentials`; create a new `Credentials` to reload the certificate authorities.

## Limit redirect hops and resolve relative Location headers

Before this change, for GET requests, paginated list requests, and search requests, the library followed same-origin 301 and 307 redirects without a hop limit. On a redirect loop, the library kept sending requests and never fulfilled the promise. The library did not resolve a relative `Location` header such as `/repositories/123/issues` against the request URL, so the follow-up request failed with status `0` and `Unable to parse URL: <location>`.

Now the library resolves relative `Location` headers against the request URL before checking the origin and follows at most 5 redirects per request. If a server redirects again after 5 hops, the library stops and fulfills the promise with a `RedirectRefused` error with the redirect's HTTP status and the message `Too many redirects`. If a redirect has an invalid `Location` header, the library stops and fulfills the promise with a `RedirectRefused` error with the redirect's HTTP status and the message `Invalid redirect Location: <location>`.

## Follow same-origin redirects for every method

Before this change, the library followed only 301 and 307 redirects and only on GET requests. Write operations such as `CreateLabel`, `CreateRelease`, `CreateIssueComment`, and `DeleteLabel` failed when GitHub returned a 307 or 308 redirect (for example, after a repository rename), and GET requests failed on 302 and 308 redirects.

Now JSON GET requests, paginated list requests, and search requests follow up to 5 same-origin 301, 302, 307, or 308 redirects (the gist star check does not follow redirects). POST, PATCH, PUT, and DELETE requests follow up to 5 same-origin 307 or 308 redirects, resending the same method and request body. On POST, PATCH, PUT, and DELETE requests, the library does not follow 301, 302, or 303 redirects. For every redirect it handles, the library resolves relative `Location` headers against the request URL, refuses cross-origin targets, and stops after 5 hops.

## Remove Repository.has_downloads for GitHub REST API 2026-03-10

GitHub removed the `has_downloads` field from repository responses in REST API version `2026-03-10`. Because every request now sends `X-GitHub-Api-Version: 2026-03-10`, we removed `has_downloads` from `Repository` and `has_downloads'` from `Repository.create`.

Remove any reads of `Repository.has_downloads`. If you call `Repository.create` directly, remove the `has_downloads'` argument.

Before:

```pony
env.out.print("Issues: " + repo.has_issues.string())
env.out.print("Downloads: " + repo.has_downloads.string())
env.out.print("Wiki: " + repo.has_wiki.string())
```

After:

```pony
env.out.print("Issues: " + repo.has_issues.string())
env.out.print("Wiki: " + repo.has_wiki.string())
```

Before (`Repository.create` call):

```pony
disabled' = false,
has_downloads' = true,
has_issues' = true,
```

After (`Repository.create` call):

```pony
disabled' = false,
has_issues' = true,
```

## Use typed IssueState and PerPage for issue list operations

We replaced the `state: String = "open"` and `per_page: (I64 | None) = None` parameters on `GetRepositoryIssues.apply` and `Repository.get_issues` with `state: IssueState = StateOpen` and `per_page: (PerPage | None) = None`.

`IssueState` is `(StateOpen | StateClosed | StateAll)`, matching `IssueSort` and `SortDirection`. Passing an invalid state is now a compile error instead of a runtime HTTP 422 from GitHub. `PerPage` is a `constrained_types` `Constrained[U64, PerPageValidator]` value. `MakePerPage` takes a `U64` and returns `PerPage` for values from 1 to 100 inclusive or `ValidationFailure` for any other value, rejecting out-of-range page sizes before you send a request.

Callers that omit `state` and either omit `per_page` or pass `per_page = None` need no change. Callers that pass `state` must pass `StateOpen`, `StateClosed`, or `StateAll`. Callers that pass a page size for `per_page` must construct a `PerPage` with `MakePerPage`.

Before:

```pony
use gh = "github_rest_api"

gh.GetRepositoryIssues(
  "ponylang",
  "ponyc",
  creds
  where state = "closed", per_page = 50)
```

After:

```pony
use ct = "constrained_types"
use gh = "github_rest_api"

let per_page: gh.PerPage =
  match \exhaustive\ gh.MakePerPage(50)
  | let pp: gh.PerPage => pp
  | let e: ct.ValidationFailure =>
    for msg in e.errors().values() do
      env.err.print(msg)
    end
    return
  end
gh.GetRepositoryIssues(
  "ponylang",
  "ponyc",
  creds
  where state = gh.StateClosed, per_page = per_page)
```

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

## Reject request URLs that are not https or that contain userinfo

Previously, the request actors ignored the URL scheme and always connected with TLS, so `http://`, `ftp://` and scheme-less `//host/...` URLs all opened a TLS connection. They also connected to URLs that contain userinfo. For `https://api.github.com@evil.example/x`, the actor connected to `evil.example` and sent it your bearer token.

Now, every request actor accepts only absolute `https` URLs without userinfo. The scheme can be in any case, so `HTTPS://api.github.com/...` still works. For any other URL, the actor does not connect and reports an `InvalidURL` error with the message `Unable to parse URL`. High-level API operations fail with that error. The same rule applies to the URL that you pass to any `by_url` operation.

The message for an invalid request URL also no longer includes the URL. Earlier releases reported `Unable to parse URL: <url>`, which could repeat a password or token from the URL. Every invalid request URL, including one with whitespace, control characters, or an empty host, now reports only `Unable to parse URL`. If your code matches on the old message, match on `Unable to parse URL` instead.

GitHub does not serve the API over plain HTTP, and every URL that the library builds or receives from GitHub uses `https`. If your code passes an `http://api.github.com/...` URL to a request actor, change it to `https`.

Before:

```pony
req.JSONRequester.get(creds, "http://api.github.com/repos/ponylang/ponyc", receiver)
```

After:

```pony
req.JSONRequester.get(creds, "https://api.github.com/repos/ponylang/ponyc", receiver)
```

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

## Time out connections that don't finish connecting within 30 seconds

Before this change, a request had no time limit while it connected. If a server accepted the TCP connection and then never completed the TLS handshake, the operation's promise was never fulfilled. If a host never answered the TCP connect at all, the request waited for the operating system to give up, which takes about two minutes on Linux, and then failed with `Unable to connect`.

Now each connection gets 30 seconds to finish the TCP connect and the TLS handshake. If it doesn't, the request fails, and the operation's promise gets a `ConnectionFailed` error whose `reason()` is `ConnectionFailedTimeout` and whose message is `Connection timed out`. Request actors report the same error to their receiver. The DNS lookup isn't part of the 30 seconds. Each redirect hop gets its own 30 seconds. The whole request must also complete within 60 seconds; see "Fail requests that do not complete within 60 seconds".

## Fail conversion when an optional field has the wrong type

Some optional fields fell back to their default when the response sent a value of the wrong type, the same as when the field was missing. A gist with `"comments_enabled": "false"` converted with `comments_enabled` set to `true`. A nested object that failed to convert, such as a gist's `owner`, became `None` without an error.

Now a present value of the wrong type, or a nested object that fails to convert, fails the conversion and the request fails with a `RequestError`, as it already did for required fields. A missing field or a `null` value still gives the same default as before. The affected fields are `Gist.owner` and `comments_enabled`; `GistFile.content`, `encoding`, and `truncated`; the `user` of `GistComment` and `GistCommit`; and `Repository.organization`, `license`, `network_count`, and `subscribers_count`.

## Rename Issue.respository_url to repository_url

`Issue` exposed GitHub's `repository_url` field under the misspelled name `respository_url`. The field is now named `repository_url`, and the matching `Issue` constructor parameter is now `repository_url'`.

Before:

```pony
let url = issue.respository_url
```

After:

```pony
let url = issue.repository_url
```

Code that constructs an `Issue` and passes the parameter by name must rename it.

Before (`Issue.create` call):

```pony
url' = url,
respository_url' = repo_url,
labels_url' = labels_url,
```

After (`Issue.create` call):

```pony
url' = url,
repository_url' = repo_url,
labels_url' = labels_url,
```

## Take credentials only from apply in the pagination converters

`PaginatedListJSONConverter` and `PaginatedSearchJSONConverter` took credentials twice: once when you created the converter and once when you called `apply`. `apply` converted the items with its own credentials, but the page's `prev_page()` and `next_page()` fetched with the constructor's credentials. Passing different credentials in the two places gave a page whose items made their own requests with one account while `prev_page()` and `next_page()` used another.

The constructors no longer take credentials. `prev_page()` and `next_page()` now use the credentials passed to `apply`, as the item conversion already did. Code that creates either converter must drop the credentials argument. Code that only calls the library's operations, such as `GetRepositoryIssues` or `SearchIssues`, needs no change.

Before:

```pony
let converter = PaginatedListJSONConverter[Issue](creds, IssueJSONConverter)
```

After:

```pony
let converter = PaginatedListJSONConverter[Issue](IssueJSONConverter)
```

`PaginatedSearchJSONConverter` changes the same way.

## Return issue comments and pull request files as paginated lists

`GetIssueComments`, `GetPullRequestFiles`, `Issue.get_comments()`, and `PullRequest.get_files()` made one request and returned that page as an array. GitHub returns these lists in pages, so an issue with more comments than fit on one page, or a pull request with more changed files, came back incomplete with no sign that more existed.

They now return a `PaginatedList`, like the library's other list operations. Read `results` for the current page and call `next_page()` to fetch the next one; `next_page()` returns `None` on the last page. Code that needs every comment or file must keep following `next_page()` until it returns `None`, as the `get-issue-comments` and `get-pull-request-files` examples do.

Before:

```pony
GetIssueComments(owner, repo, number, creds)
  .next[None]({(r: IssueCommentsOrError) =>
    match r
    | let comments: Array[IssueComment] val =>
      for c in comments.values() do env.out.print(c.body) end
    end
  })
```

After:

```pony
GetIssueComments(owner, repo, number, creds)
  .next[None]({(r: (PaginatedList[IssueComment] | RequestError)) =>
    match r
    | let page: PaginatedList[IssueComment] =>
      for c in page.results.values() do env.out.print(c.body) end
      // page.next_page() returns a Promise for the next page, or None on the
      // last page
    end
  })
```

`GetPullRequestFiles` and `PullRequest.get_files()` change the same way with `PaginatedList[PullRequestFile]`.

These single-page array types and converters are removed: `IssueComments`, `IssueCommentsOrError`, `IssueCommentsJSONConverter`, `PullRequestFiles`, `PullRequestFilesOrError`, and `PullRequestFilesJSONConverter`. `PullRequestFileJSONConverter` is new and converts a single file object, the way `IssueCommentJSONConverter` converts a single comment. Code that used a removed array converter with its own request can call `GetIssueComments.by_url` or `GetPullRequestFiles.by_url` instead, or build a `PaginatedListJSONConverter` from `IssueCommentJSONConverter` or `PullRequestFileJSONConverter`.

## Make RequestError a union of failure kinds

`RequestError` is now a union with one type for each kind of failure, so you can choose what to do by matching on the kind instead of comparing `message` strings. Before, telling a connection timeout from a TLS handshake failure meant matching `message` against `"Connection timed out"`, and a change to that wording silently changed the result.

The kinds are `ConnectionFailed`, `InvalidURL`, `RequestNotSent`, `ConnectionClosedEarly`, `RequestTimedOut`, `InvalidHTTPResponse`, `UnexpectedStatus`, `RateLimited`, `RedirectRefused`, `InvalidJSON`, and `ConversionFailed`. Each kind has methods for only the data that exists for it: `UnexpectedStatus` has `status()` and `response_body()`, `RateLimited` has `status()`, `response_body()`, and `retry_at()`, `RedirectRefused` has `status()`, and `ConnectionFailed` has `reason()`, which returns the `net` package's `ConnectionFailureReason`. Every kind has `message()`, so code that only reports a failure can call `message()` on a `RequestError` without matching. The documentation of each kind says whether retrying is safe. A 403 or 429 that GitHub sent because of a rate limit arrives as `RateLimited`, not `UnexpectedStatus`.

Reading the status and body now needs a match on `UnexpectedStatus`:

Before:

```pony
| let e: RequestError =>
  if e.status == 404 then not_found() else env.out.print(e.message) end
```

After:

```pony
| let e: UnexpectedStatus if e.status() == 404 => not_found()
| let e: RequestError => env.out.print(e.message())
```

Matching a connection timeout:

Before:

```pony
| let e: RequestError =>
  if e.message == "Connection timed out" then retry() end
```

After:

```pony
use "net"

| let e: ConnectionFailed if e.reason() is ConnectionFailedTimeout => retry()
```

`UnexpectedStatus.message()` names the status, for example `Unexpected HTTP status 404`, where `message` used to be empty. The response body is still not part of the message.

Code that builds a `RequestError`, such as a test fake for an operation, uses the kind's constructor:

Before:

```pony
let err = RequestError(404, body)
```

After:

```pony
let err = UnexpectedStatus(404, body)
```

The receiver interfaces that the request actors report to (`JSONRequesterResultReceiver`, `LinkedResultReceiver`, `DeleteResultReceiver`, and `CheckResultReceiver`) now receive a `RequestError` in `failure`:

Before:

```pony
be failure(status: U16, response_body: String, message: String) =>
  ...
```

After:

```pony
be failure(err: RequestError) =>
  ...
```

Code that calls `failure` on one of the library's own receivers, such as `ResultReceiver` or `PaginatedResultReceiver`, now passes a `RequestError` too, for example `receiver.failure(UnexpectedStatus(404, body))`.

## Report GitHub rate limits as RateLimited

When GitHub rate limits a request, the request now fails with `RateLimited` instead of a plain 403 or 429 status. Before, telling a rate limit from a permission failure meant looking for "rate limit" in the response body, and the response headers that say when to retry were not available.

`RateLimited` has `status()`, `response_body()`, and `retry_at()`. `retry_at()` is when GitHub says you can retry, in UTC epoch seconds. When GitHub sends `retry-after` as a number of seconds, the library adds those seconds to the time the response arrived. Otherwise, when no requests are left in the current window, `retry_at()` is GitHub's `x-ratelimit-reset` time. When GitHub gives no time, `retry_at()` is `None`, and GitHub asks clients to wait at least a minute. `message()` includes the time, for example `Rate limited by GitHub; retry at 2026-12-05 01:00:00 UTC`.

```pony
use "time"

match result
| let e: RateLimited =>
  match e.retry_at()
  | let epoch: I64 => retry_in((epoch - Time.seconds()).max(0))
  | None => retry_in(60)
  end
| let e: RequestError => env.out.print(e.message())
end
```

A reset time comes from GitHub's clock and can already be in the past, so clamp the wait at zero as above.

A 403 or 429 is reported as `RateLimited` when it has a `retry-after` header or when GitHub's error message says "rate limit"; any other 403 or 429 is still `UnexpectedStatus`.

## Fail requests that do not complete within 60 seconds

A server that sent a little data at least once a minute could keep a request open, and its promise unfulfilled, for as long as it liked. Every read reset the 60-second idle timeout, and nothing else limited a request once its connection was ready.

Now every request must complete within 60 seconds of starting. The time spent on the DNS lookup, the connect, the TLS handshake, every redirect hop, and the response all counts toward the 60 seconds. When the 60 seconds run out, the request fails with the new `RequestTimedOut` kind of `RequestError`, whose message is `Request did not complete within 60 seconds`. The request may have been sent, and GitHub may have acted on it, so treat it like `ConnectionClosedEarly` when deciding whether to retry. The 60 seconds can't be changed, and they apply to a slow but healthy response too: a response that takes longer than 60 seconds to arrive now fails.

```pony
match result
| RequestTimedOut => env.out.print("GitHub took too long; try again later")
| let e: RequestError => env.out.print(e.message())
end
```

## Accept null values in Release, User, and License fields

The library required these fields to be strings, but GitHub can send `null` for them: a release's `name`, `body`, `published_at`, `tarball_url`, and `zipball_url`, a user's `gravatar_id`, and a license's `url` and `spdx_id`. A response with `null` in any of them failed to convert, and the request failed with a `RequestError`. A `null` `gravatar_id` in a user made every model that requires that user fail to convert, such as a repository's `owner` or an issue's `user`.

These fields are now `(String | None)`, and `None` stands for `null`. A release's `body` is also `None` when the response leaves it out.

A draft release has `null` `published_at`, `tarball_url`, and `zipball_url`, so a draft release always failed to convert. `CreateRelease` and `Repository.create_release` with `draft = true` created the draft on GitHub and then returned a `RequestError`. A draft release now converts.

A repository whose license GitHub can't identify used to come back with `license` set to `None`, because GitHub's "Other" license has a `null` `url`. Now `license` holds that license, with `name` set to `"Other"` and `url` set to `None`.

Code that reads one of these fields has to handle `None`:

Before:

```pony
env.out.print(release.name)
```

After:

```pony
match release.name
| let name: String => env.out.print(name)
| None => env.out.print("(untitled)")
end
```

The constructors of `Release`, `User`, and `License` also accept `None` for these parameters. Existing calls that pass a `String` still compile.

## Give result receivers the credentials the request was sent with

`ResultReceiver`, `PaginatedResultReceiver`, and `SearchResultReceiver` took their own credentials, separate from the ones you gave the request actor. The receiver built the model with its own credentials, so passing different credentials in the two places gave you a model whose own requests, such as `issue.get_comments()`, used different credentials than the request that fetched it.

Now `JSONRequester` and `LinkedJSONRequester` pass the credentials they sent the request with to the receiver's `success`, and the three receivers no longer take credentials. A model, and a page with its `prev_page()` and `next_page()`, always gets the credentials of the request that fetched it. Code that only calls the library's operations, such as `GetIssue` or `SearchIssues`, needs no change.

Code that creates one of the three receivers must drop the credentials argument.

Before:

```pony
let receiver = ResultReceiver[Issue](creds, p, IssueJSONConverter)
JSONRequester.get(creds, url, receiver)
```

After:

```pony
let receiver = ResultReceiver[Issue](p, IssueJSONConverter)
JSONRequester.get(creds, url, receiver)
```

`PaginatedResultReceiver` and `SearchResultReceiver` change the same way.

Code that implements `JSONRequesterResultReceiver` or `LinkedResultReceiver` must add a `creds` parameter to `success`.

Before:

```pony
be success(json: JSONNav) =>
  ...

be success(json: JSONNav, link_header: String) =>
  ...
```

After:

```pony
be success(json: JSONNav, creds: Credentials) =>
  ...

be success(json: JSONNav, link_header: String, creds: Credentials) =>
  ...
```

Code that calls `success` on one of these receivers passes the credentials too, for example `receiver.success(json, creds)` or `receiver.success(json, link_header, creds)`.

To give a model credentials other than the ones its request was sent with, implement `JSONRequesterResultReceiver` or `LinkedResultReceiver` yourself and call the converter with those credentials.

## Return a commit's changed files as a paginated list

GitHub returns a commit's changed files in pages of up to 300. `GetCommit` and `Repository.get_commit()` kept only the first page, so a commit that changed more than 300 files came back with 300 of them and no sign that more existed.

`Commit.files` is now a `PaginatedList[CommitFile]`, like the library's other lists. Read `results` for the current page and call `next_page()` for the next one; `next_page()` returns `None` on the last page. GitHub lists no more than 3000 of a commit's files, so when the pages hold 3000 files in total, the commit can have more that GitHub does not list. The `get-commit` and `get-commit-oo` examples follow every page.

When the response to `next_page()` or `prev_page()` holds a different commit, the Promise resolves to `ConversionFailed`. That happens when you fetch a commit by a branch or tag name and the name moves to another commit before you fetch the next page. Fetch by SHA to avoid it.

Before:

```pony
for f in commit.files.values() do
  env.out.print(f.filename)
end
```

After:

```pony
for f in commit.files.results.values() do
  env.out.print(f.filename)
end
// This loop reads only the first page. commit.files.next_page() returns a
// Promise for the next page, or None on the last page; the get-commit
// example follows every page.
```

`CommitJSONConverter` needs the response's `Link` header to give `files` its next and previous pages, so it is no longer a `JSONConverter[Commit]`. Its `apply` takes the header between the JSON and the credentials. Code that built a `ResultReceiver[Commit]` from it for `JSONRequester` can call `GetCommit.by_url` instead.

Before:

```pony
let commit = CommitJSONConverter(json, creds)?
```

After:

```pony
let commit = CommitJSONConverter(json, link_header, creds)?
```

`Commit.create` takes the files as a `PaginatedList[CommitFile]` instead of an `Array[CommitFile] val`. Take that list from an existing `Commit`, or convert a JSON array of files with `PaginatedListJSONConverter[CommitFile](CommitFileJSONConverter)` and an empty `Link` header.

