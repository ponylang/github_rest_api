use http_client = "http_client"
use "json"
use "net"

interface tag JSONRequesterResultReceiver
  """
  Receives the result of a JSON API request: either a parsed JSON response
  on success, or status/body/message details on failure.
  """
  be success(json: JSONNav)
  be failure(status: U16, response_body: String, message: String)

actor JSONRequester is http_client.HTTPClientConnectionActor
  """
  Issues an HTTP request that expects a JSON response. Supports GET (200), POST
  (201), and PATCH (200) methods. GET requests follow up to 5 same-origin 301,
  302, 307, or 308 redirects. POST and PATCH requests follow up to 5
  same-origin 307 or 308 redirects, resending the same method and body. For
  POST and PATCH, the requester does not follow 301, 302, or 303 responses and
  reports them as failures. The requester resolves relative `Location` values
  against the request URL. If a redirect crosses origins, has an invalid
  `Location`, or exceeds the 5-redirect limit, the requester stops and reports
  a failure with the redirect's status, an empty body, and an error message. On
  success, the requester parses the response body as JSON and delivers it to
  the receiver; on failure, the requester delivers the status code, raw
  response body, and an error message.
  """
  var _http: http_client.HTTPClientConnection = http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector = http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: JSONRequesterResultReceiver
  let _method: http_client.Method
  let _expected_status: U16
  let _body: (String | None)
  let _remaining_redirects: USize
  var _request_path: String = ""
  var _done: Bool = false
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
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    method: http_client.Method,
    expected_status: U16,
    body: (String | None),
    receiver: JSONRequesterResultReceiver,
    remaining_redirects: USize)
  =>
    _creds = creds
    _receiver = receiver
    _method = method
    _expected_status = expected_status
    _body = body
    _remaining_redirects = remaining_redirects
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
    _connect(url)

  fun ref _connect(url: String) =>
    match \exhaustive\ _OpenConnection(_creds, url, this)
    | let conn: _OpenedConnection =>
      _http = conn.http
      _request_path = conn.request_path
      _origin = conn.origin
    | let err: _InvalidRequestURL =>
      _done = true
      _fail(err.message)
    end

  fun ref _http_client_connection(): http_client.HTTPClientConnection =>
    _http

  fun ref on_connected() =>
    if _done then return end
    let hdrs = _GitHubRequestHeaders(_creds)
    match _body
    | let b: String =>
      hdrs.set("Content-Length", b.size().string())
    end
    let request = http_client.HTTPRequest(
      _method,
      _request_path,
      consume hdrs,
      match \exhaustive\ _body
      | let b: String => b.array()
      | None => None
      end)
    match \exhaustive\ _http.send_request(request)
    | http_client.SendRequestOK => None
    | http_client.ConnectionClosed =>
      if not _done then
        _done = true
        _receiver.failure(0, "", "Connection closed before response completed")
      end
    | http_client.ResponsePending =>
      if not _done then
        _done = true
        _http.close()
        _receiver.failure(0, "", "Failed to send request")
      end
    end

  fun ref on_response(response: http_client.Response val) =>
    if _done then return end
    _status = response.status
    if _ShouldFollowRedirect(_method, _status) then
      match response.headers.get("location")
      | let loc: String =>
        _done = true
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
            next.remaining)
        | let refused: _RedirectRefused =>
          _receiver.failure(_status, "", refused.message)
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
    if _done then return end
    _done = true
    _http.close()
    try
      let response = _collector.build()?
      if _status == _expected_status then
        match \exhaustive\ http_client.ResponseJSON(response)
        | let json: JSONValue =>
          _receiver.success(JSONNav(json))
        | let _: JSONParseError =>
          _receiver.failure(_status, "", "Failed to parse response")
        end
      else
        let body_str = String.from_array(response.body)
        _receiver.failure(_status, consume body_str, "")
      end
    else
      _receiver.failure(0, "", "Failed to build response")
    end

  fun ref on_connection_failure(reason: ConnectionFailureReason) =>
    if _done then return end
    _done = true
    let msg = match \exhaustive\ reason
    | ConnectionFailedDNS => "DNS resolution failed"
    | ConnectionFailedTCP => "Unable to connect"
    | ConnectionFailedSSL => "SSL handshake failed"
    | ConnectionFailedTimeout => "Connection timed out"
    | ConnectionFailedTimerError => "Connect timer failed"
    end
    _receiver.failure(0, "", consume msg)

  fun ref on_parse_error(err: http_client.ParseError) =>
    if _done then return end
    _done = true
    _http.close()
    _receiver.failure(0, "", "HTTP parse error")

  fun ref on_closed() =>
    if _done then return end
    _done = true
    _receiver.failure(0, "", "Connection closed before response completed")

  be _fail(message: String) =>
    _receiver.failure(0, "", message)
