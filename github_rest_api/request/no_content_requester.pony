use http_client = "http_client"
use "promises"
use "net"
use "time"

type DeletedOrError is (Deleted | RequestError)

actor DeletedResultReceiver
  """
  Bridges a DeleteResultReceiver to a Promise[DeletedOrError], fulfilling the
  promise with Deleted on success or a RequestError on failure.
  """
  let _p: Promise[DeletedOrError]

  new create(p: Promise[DeletedOrError]) =>
    _p = p

  be success() =>
    _p(Deleted)

  be failure(err: RequestError) =>
    _p(err)

primitive Deleted
  """
  Marker type indicating a successful deletion or no-content operation.
  """

actor NoContentRequester is
  (http_client.HTTPClientConnectionActor & _DeadlineTarget)
  """
  Issues an HTTP request that expects a 204 No Content response. Supports
  DELETE, PUT and POST. Supply a trusted URL. The destination receives
  any token and request body.

  For 307 and 308 responses with a `Location` header, the requester
  resolves the target against the request URL. It resends the method
  and body on up to 5 same-origin redirects. An invalid target, a
  different origin or a sixth redirect causes `RedirectRefused`.
  The requester reports 301, 302 and 303 as `UnexpectedStatus`.

  On success, the requester calls `receiver.success()`. On failure,
  it calls `receiver.failure()` with a `RequestError`.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector = http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: DeleteResultReceiver
  let _method: http_client.Method
  let _body: (String | None)
  let _remaining_redirects: USize
  var _request_path: String = ""
  let _deadline: U64
  let _timers: Timers = Timers
  var _done: Bool = false
  var _sent: Bool = false
  var _origin: http_client.Origin = http_client.Origin(true, "", "443")
  var _status: U16 = 0

  new delete(creds: Credentials,
    url: String,
    receiver: DeleteResultReceiver)
  =>
    """
    Issues an HTTP DELETE request expecting a 204 response.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.DELETE
    _body = None
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new put(creds: Credentials,
    url: String,
    receiver: DeleteResultReceiver)
  =>
    """
    Issues an HTTP PUT request with no body, expecting a 204 response. Used for
    operations like starring a gist.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.PUT
    _body = None
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new post(
    creds: Credentials,
    url: String,
    body: String,
    receiver: DeleteResultReceiver)
  =>
    """
    Pass serialized JSON as `body`. The requester sends it unchanged
    with POST and expects 204 No Content. Supply a trusted URL.
    The destination receives the body and any token.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.POST
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    method: http_client.Method,
    body: (String | None),
    receiver: DeleteResultReceiver,
    remaining_redirects: USize,
    deadline: U64)
  =>
    _creds = creds
    _receiver = receiver
    _method = method
    _body = body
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
    let data =
      match \exhaustive\ _body
      | let body: String =>
        hdrs.set("Content-Type", "application/json")
        hdrs.set("Content-Length", body.size().string())
        body.array()
      | None =>
        hdrs.set("Content-Length", "0")
        None
      end
    let request =
      http_client.HTTPRequest(_method, _request_path, consume hdrs, data)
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
    On a 307 or 308 response with a `Location` header, resolves `Location`
    against the request URL and follows a valid same-origin redirect within
    the hop limit, or reports a `RedirectRefused` failure to the receiver.
    """
    if _done then return end
    _status = response.status
    if _ShouldFollowRedirect(_method, _status) then
      match response.headers.get("location")
      | let loc: String =>
        _finish()
        _http.close()
        match \exhaustive\ _ResolveRedirect(
          _origin, _request_path, loc, _remaining_redirects)
        | let next: _FollowRedirect =>
          NoContentRequester._redirect(
            _creds,
            next.url,
            _method,
            _body,
            _receiver,
            next.remaining,
            _deadline)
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
    Reports success to the receiver for a 204 response, and a failure
    otherwise.
    """
    if _done then return end
    _finish()
    _http.close()
    if _status == 204 then
      _receiver.success()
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
