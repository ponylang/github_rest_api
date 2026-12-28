"""
HTTP request infrastructure for the GitHub REST API.

Pass `Credentials` to configure authentication and TLS for any request actor.
Build its token with `MakeGitHubToken`, which returns a `GitHubToken` for a
valid string and a `ValidationFailure` otherwise. The request actors are:

- `JSONRequester`: sends a GET, POST, PUT, DELETE or PATCH request and parses
  a JSON response. Use `delete_with_body` to send a body with DELETE.
  Use `post_binary` to send bytes with POST. For PUT, use `put` for 200,
  `put_created` for 201 or `put_accepted` for 202.
- `BinaryRequester`: downloads a release asset to a file. The promise
  returns the byte count, a `RequestError` or `DownloadWriteFailed`.
- `LinkedJSONRequester`: sends a GET request for a paginated JSON response
  and returns the HTTP `Link` header alongside the JSON body.
- `NoContentRequester` checks the response status and ignores any success
  body. `post`, `put`, `put_with_body` and `delete` expect 204.
  `post_created` expects 201. `post_accepted` expects 202.
  Use `put_with_body`, `post` or `post_created` to send JSON.
- `CheckRequester`: sends a GET request for a boolean membership or status
  check that returns `204 No Content` (true) or `404 Not Found` (false).

Every request actor in this package sends `X-GitHub-Api-Version: 2026-03-10`.

A request URL must be an absolute `https` URL with a host and without userinfo,
such as `https://api.github.com/repos/ponylang/ponyc`, and must not contain
ASCII whitespace or control characters. For a URL that breaks these rules, the
request actor does not connect and reports an `InvalidURL` error whose
`message()` is `Unable to parse URL`. The message does not include the URL.

If a connection does not finish the TCP connect and the TLS handshake within
30 seconds, the request actor reports a `ConnectionFailed` error whose
`reason()` is `ConnectionFailedTimeout`. The DNS lookup is not part of the 30
seconds. Each redirect hop gets its own 30 seconds. If the connect timer cannot
be started, `reason()` is `ConnectionFailedTimerError`.

`JSONRequester.post_binary` and `BinaryRequester.get` have 300 seconds.
Other requests have 60 seconds. The deadline covers the DNS lookup,
TCP connect, TLS handshake, redirects, request and response. Activity does
not extend it. When time runs out, the request actor reports
`RequestTimedOut`. A DNS lookup that hangs delays the failure until the
lookup returns. A lookup that then fails gives `ConnectionFailed`.

The connection has a 60-second idle timeout. If the connection accepts the
request and closes before the response completes, the requester reports
`ConnectionClosedEarly` while time remains. GitHub might have received
only part of the request.

Each HTTP failure reaches the caller as a `RequestError`. This union has
one type for each kind of failure. Match on the kind to decide what to do.
If GitHub limits the request rate, `RateLimited` carries the time GitHub
gave for retrying, if the response has one.
"""
