use http_client = "http_client"
use "promises"
use "net"
use "time"

type BoolOrError is (Bool | RequestError)

actor BoolResultReceiver
  """
  Bridges a CheckResultReceiver to a Promise[BoolOrError], fulfilling the
  promise with true, false, or a RequestError.
  """
  let _p: Promise[BoolOrError]

  new create(p: Promise[BoolOrError]) =>
    _p = p

  be success(value: Bool) =>
    _p(value)

  be failure(err: RequestError) =>
    _p(err)

actor CheckRequester is
  (http_client.HTTPClientConnectionActor & _DeadlineTarget)
  """
  Issues an HTTP GET request and interprets the status code as a boolean: 204
  means true, 404 means false, and any other status is treated as a failure.
  Used for GitHub API endpoints that answer yes/no questions via status codes
  (e.g., checking whether a gist is starred or a user can be assigned).
  Follows up to 5 same-origin 301, 302, 307, or 308 redirects, resolving
  relative `Location` values against the request URL. If a redirect crosses
  origins, has an invalid `Location`, or exceeds the 5-redirect limit, the
  requester stops and reports a `RedirectRefused` failure.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector = http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: CheckResultReceiver
  let _remaining_redirects: USize
  var _request_path: String = ""
  let _deadline: U64
  let _timers: Timers = Timers
  var _done: Bool = false
  var _sent: Bool = false
  var _origin: http_client.Origin = http_client.Origin(true, "", "443")
  var _status: U16 = 0

  new create(creds: Credentials,
    url: String,
    receiver: CheckResultReceiver)
  =>
    """
    Issues an HTTP GET request interpreting 204 as true and 404 as false.
    """
    _creds = creds
    _receiver = receiver
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    receiver: CheckResultReceiver,
    remaining_redirects: USize,
    deadline: U64)
  =>
    _creds = creds
    _receiver = receiver
    _remaining_redirects = remaining_redirects
    _deadline = deadline
    _connect(url)

  fun ref _connect(url: String) =>
    if _RequestDeadline.remaining(_deadline, Time.nanos()) is None then
      _finish()
      _receiver.failure(RequestTimedOut)
      return
    end
    match \exhaustive\ _OpenConnection(_creds, url, this)
    | let conn: _OpenedConnection =>
      _http = conn.http
      _request_path = conn.request_path
      _origin = conn.origin
      _start_deadline()
    | let err: _InvalidRequestURL =>
      _finish()
      _fail(err.message)
    end

  fun ref _start_deadline() =>
    match \exhaustive\ _RequestDeadline.remaining(_deadline, Time.nanos())
    | let left: U64 => _timers(Timer(_DeadlineNotify(this), left))
    | None => _deadline_reached()
    end

  be _deadline_reached() =>
    if _done then return end
    _finish()
    _http.close()
    _receiver.failure(RequestTimedOut)

  fun ref _finish() =>
    _done = true
    _timers.dispose()

  fun ref _http_client_connection(): http_client.HTTPClientConnection =>
    _http

  fun ref on_connected() =>
    """
    Sends the request, or reports a `RequestNotSent` failure to the receiver
    if the request cannot be sent.
    """
    if _done then return end
    let hdrs = _GitHubRequestHeaders(_creds)
    let request =
      http_client.HTTPRequest(
        http_client.GET,
        _request_path,
        consume hdrs)
    match \exhaustive\ _http.send_request(request)
    | http_client.SendRequestOK =>
      // After a write error, on_closed can run inside send_request and still
      // be followed by SendRequestOK. It then reads _sent as false and reports
      // RequestNotSent; _done makes this assignment harmless.
      _sent = true
    | http_client.ConnectionClosed =>
      if not _done then
        _finish()
        _receiver.failure(RequestNotSent)
      end
    | http_client.ResponsePending =>
      if not _done then
        _finish()
        _http.close()
        _receiver.failure(RequestNotSent)
      end
    end

  fun ref on_response(response: http_client.Response val) =>
    """
    On a 301, 302, 307, or 308 response with a `Location` header, resolves
    `Location` against the request URL and follows a valid same-origin
    redirect within the hop limit, or reports a `RedirectRefused` failure to
    the receiver.
    """
    if _done then return end
    _status = response.status

    if _ShouldFollowRedirect(http_client.GET, _status) then
      match response.headers.get("location")
      | let loc: String =>
        _finish()
        _http.close()
        match \exhaustive\ _ResolveRedirect(
          _origin, _request_path, loc, _remaining_redirects)
        | let next: _FollowRedirect =>
          CheckRequester._redirect(
            _creds, next.url, _receiver, next.remaining, _deadline)
        | let refused: _RedirectDenied =>
          _receiver.failure(RedirectRefused(_status, refused.message))
        end
        return
      end
    end

    _collector = http_client.ResponseCollector
    _collector.set_response(response)

  fun ref on_body_chunk(data: Array[U8] val) =>
    if _done then return end
    _collector.add_chunk(data)

  fun ref on_response_complete() =>
    """
    Reports true to the receiver for a 204 response, false for a 404, and a
    failure otherwise.
    """
    if _done then return end
    _finish()
    _http.close()
    if _status == 204 then
      _receiver.success(true)
    elseif _status == 404 then
      _receiver.success(false)
    else
      try
        let response = _collector.build()?
        _receiver.failure(_StatusFailure(response, Time.seconds()))
      else
        _receiver.failure(InvalidHTTPResponse)
      end
    end

  fun ref on_connection_failure(reason: ConnectionFailureReason) =>
    if _done then return end
    _finish()
    _receiver.failure(ConnectionFailed(reason))

  fun ref on_parse_error(err: http_client.ParseError) =>
    """
    Reports an `InvalidHTTPResponse` failure to the receiver.
    """
    if _done then return end
    _finish()
    _http.close()
    _receiver.failure(InvalidHTTPResponse)

  fun ref on_closed() =>
    if _done then return end
    _finish()
    _receiver.failure(_ClosedFailure(_deadline, Time.nanos(), _sent))

  be _fail(message: String) =>
    _receiver.failure(InvalidURL(message))
