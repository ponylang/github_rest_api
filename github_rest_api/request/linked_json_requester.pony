use http_client = "http_client"
use "json"
use "net"
use "time"

actor LinkedJSONRequester
  is (http_client.HTTPClientConnectionActor & _DeadlineTarget)
  """
  Issues an HTTP GET request and delivers the JSON response, the `Link`
  header, and the credentials it sent the request with to a
  `LinkedResultReceiver`. Follows
  up to 5 same-origin 301, 302, 307, or 308 redirects, resolving relative
  `Location` values against the request URL. If a redirect crosses origins,
  has an invalid `Location`, or exceeds the 5-redirect limit, the requester
  stops and reports a `RedirectRefused` failure.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector =
    http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: LinkedResultReceiver
  let _remaining_redirects: USize
  var _request_path: String = ""
  let _deadline: U64
  let _timers: Timers = Timers
  var _done: Bool = false
  var _sent: Bool = false
  var _origin: http_client.Origin = http_client.Origin(true, "", "443")
  var _status: U16 = 0
  var _link_header: String = ""

  new create(
    creds: Credentials,
    url: String,
    receiver: LinkedResultReceiver)
  =>
    """
    Issues an HTTP GET request expecting a 200 response with JSON
    body and Link header for pagination.
    """
    _creds = creds
    _receiver = receiver
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    receiver: LinkedResultReceiver,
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

  fun ref _http_client_connection()
    : http_client.HTTPClientConnection
  =>
    _http

  fun ref on_connected() =>
    """
    Sends the GET request, or reports a `RequestNotSent` failure to the
    receiver if the request cannot be sent.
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
    Handles the HTTP response headers. On a 301, 302, 307, or 308 response with
    a `Location` header, resolves `Location` against the request URL and
    follows a valid same-origin redirect within the hop limit, or reports a
    failure to the receiver.
    """
    if _done then return end
    _status = response.status
    _link_header =
      match \exhaustive\ response.headers.get("link")
      | let h: String => h
      | None => ""
      end

    if _ShouldFollowRedirect(http_client.GET, _status) then
      match response.headers.get("location")
      | let loc: String =>
        _finish()
        _http.close()
        match \exhaustive\ _ResolveRedirect(
          _origin, _request_path, loc, _remaining_redirects)
        | let next: _FollowRedirect =>
          LinkedJSONRequester._redirect(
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
    Reports the parsed JSON body, the `Link` header, and the credentials the
    request was sent with to the receiver for a 200 response, and a failure
    otherwise.
    """
    if _done then return end
    _finish()
    _http.close()
    try
      let response = _collector.build()?
      if _status == 200 then
        match \exhaustive\ http_client.ResponseJSON(
          response)
        | let json: JSONValue =>
          _receiver.success(JSONNav(json), _link_header, _creds)
        | let _: JSONParseError =>
          _receiver.failure(InvalidJSON)
        end
      else
        _receiver.failure(_StatusFailure(response, Time.seconds()))
      end
    else
      _receiver.failure(InvalidHTTPResponse)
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
