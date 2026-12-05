use "net"

type RequestError is
  ( ConnectionFailed
  | InvalidURL
  | RequestNotSent
  | ConnectionClosedEarly
  | InvalidHTTPResponse
  | UnexpectedStatus
  | RedirectRefused
  | InvalidJSON
  | ConversionFailed )
  """
  A failed GitHub API request. Every operation fulfills its promise with
  either its result or a `RequestError`.

  Each kind of failure is its own type and has only the fields that exist for
  it: `UnexpectedStatus` has the status and the response body, and
  `ConnectionFailed` has the `net` package's reason. Match on the kind to
  decide what to do. Every kind has `message()`, which describes the failure
  for a person to read and never includes the response body, so code that
  only reports the failure can call `message()` without matching.

  ```pony
  match result
  | let repo: Repository => ...
  | let e: UnexpectedStatus if e.status == 404 => ...
  | let e: ConnectionFailed => retry()
  | let e: RequestError => env.out.print(e.message())
  end
  ```
  """

class val ConnectionFailed
  """
  The connection could not be opened, so the request was not sent. `reason`
  says why: DNS resolution, the TCP connect, or the TLS handshake failed, the
  connect and handshake took longer than 30 seconds
  (`ConnectionFailedTimeout`), or the connect timer could not be started.
  Retrying is safe for every method.
  """
  let reason: ConnectionFailureReason

  new val create(reason': ConnectionFailureReason) =>
    """
    The connection could not be opened for `reason'`.
    """
    reason = reason'

  fun message(): String =>
    """
    A description of `reason`, such as "Connection timed out".
    """
    _ConnectionFailureMessage(reason)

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
  such as a POST, can repeat the change. The idle timeout, which closes a
  connection that receives nothing for 60 seconds after the request is sent,
  also gives this kind.
  """
  fun message(): String =>
    """
    Returns "Connection closed before response completed".
    """
    "Connection closed before response completed"

primitive InvalidHTTPResponse
  """
  The response could not be read as HTTP or assembled after it was read, or
  it was larger than a limit: 8 KiB for the status line, 8 KiB for all header
  lines together, 8 KiB for all trailer lines together, 128 bytes for a
  chunk-size line, and 10 MiB for the body. GitHub received the request and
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
  The response had a status the operation does not treat as success. A 3xx
  redirect that the requester does not follow, such as a 303 or a 301 for a
  POST, and a redirect with no `Location` header also give this kind. GitHub
  received the request; whether it acted on it depends on the status. A 5xx
  can follow a change that did happen, so retrying a request that changes
  something can repeat the change.
  """
  let status: U16
  let response_body: String

  new val create(status': U16, response_body': String) =>
    """
    The response had status `status'` and body `response_body'`.
    """
    status = status'
    response_body = response_body'

  fun message(): String =>
    """
    Returns "Unexpected HTTP status " followed by the status, such as
    "Unexpected HTTP status 404". The response body is in `response_body`,
    not in the message.
    """
    "Unexpected HTTP status " + status.string()

class val RedirectRefused
  """
  The response was a redirect of a kind the requester follows for this
  method, and the requester refused it because the target is on another
  origin, the `Location` is present but not valid, or the request already
  used up its redirects. GitHub answered with a redirect, so it did not act on
  the request, and retrying it fails the same way.
  """
  let status: U16
  let _message: String

  new val create(status': U16, message': String) =>
    """
    The requester refused a redirect with status `status'`; `message'` says
    why.
    """
    status = status'
    _message = message'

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
  for example because a required field was missing or had the wrong type.
  The response had the expected status, so GitHub acted on the request, and
  retrying a request that changes something, such as a POST, repeats the
  change.
  """
  fun message(): String =>
    """
    Returns "Unable to convert json response".
    """
    "Unable to convert json response"
