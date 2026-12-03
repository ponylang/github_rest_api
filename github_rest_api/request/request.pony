"""
HTTP request infrastructure for the GitHub REST API.

Pass `Credentials` to configure authentication and TLS for any request actor.
Build its token with `MakeGitHubToken`, which returns a `GitHubToken` for a
valid string and a `ValidationFailure` otherwise. The request actors are:

- `JSONRequester`: sends a GET, POST, or PATCH request and parses a JSON
  response.
- `LinkedJSONRequester`: sends a GET request for a paginated JSON response
  and returns the HTTP `Link` header alongside the JSON body.
- `NoContentRequester`: sends a PUT or DELETE request that expects a
  `204 No Content` response.
- `CheckRequester`: sends a GET request for a boolean membership or status
  check that returns `204 No Content` (true) or `404 Not Found` (false).

Every request actor in this package sends `X-GitHub-Api-Version: 2026-03-10`.

A request URL must be an absolute `https` URL with a host and without userinfo,
such as `https://api.github.com/repos/ponylang/ponyc`, and must not contain
ASCII whitespace or control characters. For a URL that breaks these rules, the
request actor does not connect and reports status `0` with the message
`Unable to parse URL`. The message does not include the URL.

If a connection does not finish the TCP connect and the TLS handshake within
30 seconds, the request actor reports status `0` with the message
`Connection timed out`. The DNS lookup is not part of the 30 seconds. Each
redirect hop gets its own 30 seconds. If the connect timer cannot be started,
the request actor reports status `0` with the message `Connect timer failed`.
Once the connection is ready, only the 60-second idle timeout applies: a
server that sends data at least once every 60 seconds is not timed out.
"""
