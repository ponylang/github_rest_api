use http_client = "http_client"
use "json"
use "net"
use "time"

actor JSONRequester is
  (http_client.HTTPClientConnectionActor & _DeadlineTarget)
  """
  Send an HTTP request that expects a JSON response. GET, DELETE and PATCH
  expect status 200. For PUT, use `put` for 200, `put_created` for 201
  and `put_accepted` for 202.
  For POST, use `post` when the endpoint returns 201
  and `post_ok` when it returns 200. Use `post_binary` for a binary body and
  a 201 JSON response.

  Use `delete_with_body` for DELETE endpoints that require a request body.
  Use `delete` for DELETE endpoints that take no body.

  Supply a trusted URL. The destination receives the request body, if any,
  and any bearer token in your credentials.

  GET requests follow up to 5 same-origin 301, 302, 307, or 308 redirects.
  POST, PUT, DELETE and PATCH follow up to 5 same-origin 307 or 308 redirects.
  They resend the same method and body, if any. For these methods, the
  requester reports 301, 302 and 303 responses as failures.
  The requester resolves relative `Location` values against the request URL.
  If a redirect crosses origins, has an invalid `Location`, or exceeds the
  5-redirect limit, the requester stops and reports
  a `RedirectRefused` failure. On success, the requester parses the response
  body as JSON and delivers it, and the credentials it sent the request with,
  to the receiver; on failure, it delivers a `RequestError`.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector = http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: JSONRequesterResultReceiver
  let _method: http_client.Method
  let _expected_status: U16
  let _body: (String | Array[U8] val | None)
  let _remaining_redirects: USize
  var _request_path: String = ""
  let _deadline: U64
  let _timers: Timers = Timers
  var _done: Bool = false
  var _sent: Bool = false
  var _origin: http_client.Origin = http_client.Origin(true, "", "443")
  var _status: U16 = 0

  new get(creds: Credentials,
    url: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Issues an HTTP GET request expecting a 200 response with a JSON body.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.GET
    _expected_status = 200
    _body = None
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new delete(creds: Credentials,
    url: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Sends a DELETE request without a body and expects a 200 JSON response.
    Use `NoContentRequester.delete` for endpoints that return 204.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.DELETE
    _expected_status = 200
    _body = None
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new delete_with_body(creds: Credentials,
    url: String,
    body: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Sends DELETE with a request body and expects a 200 JSON response.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.DELETE
    _expected_status = 200
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    method: http_client.Method,
    expected_status: U16,
    body: (String | Array[U8] val | None),
    receiver: JSONRequesterResultReceiver,
    remaining_redirects: USize,
    deadline: U64)
  =>
    _creds = creds
    _receiver = receiver
    _method = method
    _expected_status = expected_status
    _body = body
    _remaining_redirects = remaining_redirects
    _deadline = deadline
    _connect(url)

  new post(creds: Credentials,
    url: String,
    body: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Issues an HTTP POST request expecting a 201 response with a JSON body.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.POST
    _expected_status = 201
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new post_binary(creds: Credentials,
    url: String,
    body: Array[U8] val,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Sends the bytes as `application/octet-stream` and expects a 201 JSON
    response. Allow memory for several file-sized buffers per upload.
    The 300-second deadline includes the upload. A timeout does not
    guarantee that the upload stopped.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.POST
    _expected_status = 201
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.binary_from_now()
    _connect(url)

  new post_ok(creds: Credentials,
    url: String,
    body: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Issues an HTTP POST request expecting a 200 response with a JSON body.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.POST
    _expected_status = 200
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new put(creds: Credentials,
    url: String,
    body: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Issues an HTTP PUT request expecting a 200 response with a JSON body.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.PUT
    _expected_status = 200
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new put_created(creds: Credentials,
    url: String,
    body: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Issues an HTTP PUT request expecting a 201 response with a JSON body.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.PUT
    _expected_status = 201
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new put_accepted(creds: Credentials,
    url: String,
    body: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Issues an HTTP PUT request expecting a 202 response with a JSON body.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.PUT
    _expected_status = 202
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
    _connect(url)

  new patch(creds: Credentials,
    url: String,
    body: String,
    receiver: JSONRequesterResultReceiver)
  =>
    """
    Issues an HTTP PATCH request expecting a 200 response with a JSON body.
    """
    _creds = creds
    _receiver = receiver
    _method = http_client.PATCH
    _expected_status = 200
    _body = body
    _remaining_redirects = _MaxRedirects()
    _deadline = _RequestDeadline.from_now()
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
    match _body
    | let data: Array[U8] val =>
      hdrs.set("Content-Type", "application/octet-stream")
      hdrs.set("Content-Length", data.size().string())
    | let b: String =>
      hdrs.set("Content-Length", b.size().string())
    end
    let request =
      http_client.HTTPRequest(
        _method,
        _request_path,
        consume hdrs,
        match \exhaustive\ _body
        | let b: String => b.array()
        | let data: Array[U8] val => data
        | None => None
        end)
    match \exhaustive\ _SendFailure(_http.send_request(request))
    | None =>
      // If on_closed ran inside send_request, _done already prevents a
      // second result.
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
    On a 307 or 308 response with a `Location` header, or a 301 or 302 for a
    GET, resolves `Location` against the request URL and follows a valid
    same-origin redirect within the hop limit, or reports a `RedirectRefused`
    failure to the receiver.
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
          JSONRequester._redirect(
            _creds,
            next.url,
            _method,
            _expected_status,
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
    Reports the parsed JSON body and the credentials the request was sent
    with to the receiver when the response has the expected status, and a
    failure otherwise.
    """
    if _done then return end
    _finish()
    _http.close()
    try
      let response = _collector.build()?
      if _status == _expected_status then
        match \exhaustive\ http_client.ResponseJSON(response)
        | let json: JSONValue =>
          _receiver.success(JSONNav(json), _creds)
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
