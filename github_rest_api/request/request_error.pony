use "net"
use "time"

type RequestError is
  ( ConnectionFailed
  | InvalidURL
  | RequestNotSent
  | ConnectionClosedEarly
  | RequestTimedOut
  | InvalidHTTPResponse
  | UnexpectedStatus
  | RateLimited
  | RedirectRefused
  | InvalidJSON
  | ConversionFailed )
  """
  A failed GitHub API request. Every operation fulfills its promise with
  its result or a `RequestError`. A download can also return
  `DownloadWriteFailed` for a file error.

  Each kind of failure is its own type and has methods for only the data that
  exists for it: `UnexpectedStatus` has `status()` and `response_body()`, and
  `ConnectionFailed` has `reason()`, the `net` package's reason. Match on the
  kind to decide what to do. Every kind has `message()`, which describes the
  failure for a person to read and never includes the response body, so code
  that only reports the failure can call `message()` without matching.

  ```pony
  match result
  | let repo: Repository => ...
  | let e: UnexpectedStatus if e.status() == 404 => ...
  | let e: ConnectionFailed => retry()
  | let e: RequestError => env.out.print(e.message())
  end
  ```
  """

class val ConnectionFailed
  """
  The connection could not be opened, so the request was not sent.
  `reason()` says why: DNS resolution, the TCP connect, or the TLS handshake
  failed, the connect and handshake took longer than 30 seconds
  (`ConnectionFailedTimeout`), or the connect timer could not be started.
  Retrying is safe for every method.
  """
  let _reason: ConnectionFailureReason

  new val create(reason': ConnectionFailureReason) =>
    """
    The connection could not be opened for `reason'`.
    """
    _reason = reason'

  fun reason(): ConnectionFailureReason =>
    """
    Why the connection could not be opened.
    """
    _reason

  fun message(): String =>
    """
    A description of `reason()`, such as "Connection timed out".
    """
    _ConnectionFailureMessage(_reason)

class val InvalidURL
  """
  The request was never sent because its URL was not valid: a URI template
  did not parse, or a request URL did not meet the package's rules for
  request URLs. The URL can come from the caller or from GitHub data, such as
  a URL template in a model or a `Link` header target. Retrying the same
  request fails the same way.
  """
  let _message: String

  new val create(message': String) =>
    """
    The URL was not valid; `message'` says why.
    """
    _message = message'

  fun message(): String =>
    """
    Why the URL was not valid.
    """
    _message

primitive RequestNotSent
  """
  The connection closed before any of the request was written to the network.
  Retrying is safe for every method.
  """
  fun message(): String =>
    """
    Returns "Failed to send request".
    """
    "Failed to send request"

primitive ConnectionClosedEarly
  """
  The connection closed after the request was handed to it and before the
  response was complete. The request may have been only partly written, or
  GitHub may have acted on it, so retrying a request that changes something,
  such as a POST, can repeat the change.
  """
  fun message(): String =>
    """
    Returns "Connection closed before response completed".
    """
    "Connection closed before response completed"

primitive RequestTimedOut
  """
  The request exceeded its deadline. Binary transfers have 300 seconds.
  Other requests have 60 seconds. The deadline covers the DNS lookup,
  TCP connect, TLS handshake, redirects, request and response. The request
  may have reached GitHub. If GitHub acted on it, retrying a request that
  changes something, such as a POST, can repeat the change.
  """
  fun message(): String =>
    """
    Returns "Request deadline exceeded".
    """
    "Request deadline exceeded"

primitive InvalidHTTPResponse
  """
  The response could not be read as HTTP or assembled after it was read, or
  it was larger than a limit: 8 KiB for the status line, 8 KiB for all header
  lines together, 8 KiB for all trailer lines together, 128 bytes for a
  chunk-size line, and 10 MiB for the body. A successful release asset
  download has a 2 GiB body limit instead. GitHub received the request and
  may have acted on it, so retrying a request that changes something, such as
  a POST, can repeat the change.
  """
  fun message(): String =>
    """
    Returns "HTTP parse error".
    """
    "HTTP parse error"

class val UnexpectedStatus
  """
  The response had a status the operation does not treat as success, and it
  is not a rate limit (see `RateLimited` for that rule). A 3xx redirect that
  the requester does not follow, such as a 303 or a 301 for a POST, and a
  redirect with no `Location` header also give this kind. GitHub received the
  request; whether it acted on it depends on the status. A 5xx can follow a
  change that did happen, so retrying a request that changes something can
  repeat the change.
  """
  let _status: U16
  let _response_body: String

  new val create(status': U16, response_body': String) =>
    """
    The response had status `status'`. The caller receives `response_body'`,
    which is empty after a download redirect.
    """
    _status = status'
    _response_body = response_body'

  fun status(): U16 =>
    """
    The response's HTTP status.
    """
    _status

  fun response_body(): String =>
    """
    The body of the response. It can include the caller's IP address.
    After a download redirect this returns an empty string to avoid
    exposing a signed URL.
    """
    _response_body

  fun message(): String =>
    """
    Returns "Unexpected HTTP status " followed by the status, such as
    "Unexpected HTTP status 404". See `response_body()` for when the
    response body is available.
    """
    "Unexpected HTTP status " + _status.string()

class val RateLimited
  """
  GitHub refused the request because the caller exceeded a rate limit.
  GitHub's documentation asks clients to wait before retrying and warns that
  requests made while rate limited can get an integration banned. It does not
  say whether a refused request was carried out. `status()` is 403 or 429.
  See `response_body()` for when the response body is available.

  A 403 or 429 is a rate limit when it has a `retry-after` header or when
  GitHub's error message says "rate limit"; any other 403 or 429 is an
  `UnexpectedStatus`. The message check follows GitHub's current wording for
  primary and secondary rate limits. If that wording changes, a rate limit
  without `retry-after` arrives as an `UnexpectedStatus`.

  `retry_at()` is when GitHub says the caller can retry, in UTC epoch seconds.
  When `retry-after` is a number of seconds, the requester adds those seconds
  to the time the response arrived. Otherwise, when the response says no
  requests are left in the window, `retry_at()` is the `x-ratelimit-reset`
  time. Otherwise GitHub gave no time, `retry_at()` is `None`, and GitHub asks
  clients to wait at least a minute and back off further if the limit
  persists. A reset time comes from GitHub's clock and can already be in the
  past; treat a past time as no wait.
  """
  let _status: U16
  let _response_body: String
  let _retry_at: (I64 | None)

  new val create(
    status': U16,
    response_body': String,
    retry_at': (I64 | None))
  =>
    """
    The rate limit response had status `status'`. The caller receives
    `response_body'`, which is empty after a download redirect.
    `retry_at'` is the retry time in UTC epoch seconds, or `None` when
    GitHub gives no time.
    """
    _status = status'
    _response_body = response_body'
    _retry_at = retry_at'

  fun status(): U16 =>
    """
    The response's HTTP status: 403 or 429.
    """
    _status

  fun response_body(): String =>
    """
    The body of the response. It can include the caller's IP address.
    After a download redirect this returns an empty string to avoid
    exposing a signed URL.
    """
    _response_body

  fun retry_at(): (I64 | None) =>
    """
    When GitHub says the caller can retry, in UTC epoch seconds, or `None`
    when GitHub gave no time.
    """
    _retry_at

  fun message(): String =>
    """
    Says that GitHub rate limited the request and, when GitHub gave one, when
    to retry, for example "Rate limited by GitHub; retry at 2026-12-05
    01:00:00 UTC". The response body is not part of the message.
    """
    match _retry_at
    | let t: I64 if (t >= 0) and (t < 253402300800) =>
      try
        "Rate limited by GitHub; retry at " +
          PosixDate(t).format("%Y-%m-%d %H:%M:%S UTC")?
      else
        "Rate limited by GitHub; retry at epoch " + t.string()
      end
    | let t: I64 =>
      "Rate limited by GitHub; retry at epoch " + t.string()
    else
      "Rate limited by GitHub"
    end

class val RedirectRefused
  """
  The response was a redirect of a kind the requester follows for this
  method. The requester disallows the target origin, the `Location` is
  present but invalid, or the request already used up its redirects.
  GitHub answered with a redirect, so it did not act on the request.
  Retrying it fails the same way.
  """
  let _status: U16
  let _message: String

  new val create(status': U16, message': String) =>
    """
    The requester refused a redirect with status `status'`; `message'` says
    why.
    """
    _status = status'
    _message = message'

  fun status(): U16 =>
    """
    The redirect's HTTP status.
    """
    _status

  fun message(): String =>
    """
    Why the requester refused the redirect.
    """
    _message

primitive InvalidJSON
  """
  The response had the operation's expected status, but its body was not
  valid JSON. GitHub acted on the request, so retrying a request that changes
  something, such as a POST, repeats the change.
  """
  fun message(): String =>
    """
    Returns "Failed to parse response".
    """
    "Failed to parse response"

primitive ConversionFailed
  """
  The response was valid JSON that did not convert to the expected model,
  for example because a required field was missing or had the wrong type, or
  because a page of a list held a different resource than the earlier pages.
  The response had the expected status, so GitHub acted on the request, and
  retrying a request that changes something, such as a POST, repeats the
  change.
  """
  fun message(): String =>
    """
    Returns "Unable to convert json response".
    """
    "Unable to convert json response"
