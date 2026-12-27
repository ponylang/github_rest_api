"""
HTTP request infrastructure for the GitHub REST API.

Pass `Credentials` to configure authentication and TLS for any request actor.
Build its token with `MakeGitHubToken`, which returns a `GitHubToken` for a
valid string and a `ValidationFailure` otherwise. The request actors are:

- `JSONRequester`: sends a GET, POST, PUT, DELETE or PATCH request and parses
  a JSON response. Use `delete_with_body` to send a body with DELETE.
  Use `post_binary` to send bytes with POST.
- `LinkedJSONRequester`: sends a GET request for a paginated JSON response
  and returns the HTTP `Link` header alongside the JSON body.
- `NoContentRequester`: sends a POST, PUT or DELETE request that expects
  a `204 No Content` response. Use `post` to send a JSON body.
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

`JSONRequester.post_binary` has a 300-second deadline. Other requests have
60 seconds. The deadline covers the DNS lookup, TCP connect, TLS handshake,
redirects, request and response. Activity does not extend it. When time runs
out, the request actor reports `RequestTimedOut`. A DNS lookup that hangs
delays the failure until the lookup returns. A lookup that then fails gives
`ConnectionFailed`.

The connection has a 60-second idle timeout. If the connection accepts the
request and closes before the response completes, the requester reports
`ConnectionClosedEarly` while time remains. GitHub might have received
only part of the request.

Every failure reaches the caller as a `RequestError`, a union with one type for
each kind of failure. Match on the kind to decide what to do. A request that
GitHub rate limited gives `RateLimited`, which carries the time GitHub gave for
retrying, if the response has one.
"""
