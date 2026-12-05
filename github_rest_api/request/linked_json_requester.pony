use http_client = "http_client"
use "json"
use "net"

actor LinkedJSONRequester
  is http_client.HTTPClientConnectionActor
  """
  Issues an HTTP GET request and delivers the JSON response and the `Link`
  header to a `LinkedResultReceiver`. Follows up to 5 same-origin 301, 302,
  307, or 308 redirects, resolving relative `Location` values against the
  request URL. If a redirect crosses origins, has an invalid `Location`, or
  exceeds the 5-redirect limit, the requester stops and reports a
  `RedirectRefused` failure.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector =
    http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: LinkedResultReceiver
  let _remaining_redirects: USize
  var _request_path: String = ""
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
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    receiver: LinkedResultReceiver,
    remaining_redirects: USize)
  =>
    _creds = creds
    _receiver = receiver
    _remaining_redirects = remaining_redirects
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
        _done = true
        _receiver.failure(RequestNotSent)
      end
    | http_client.ResponsePending =>
      if not _done then
        _done = true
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
        _done = true
        _http.close()
        match \exhaustive\ _ResolveRedirect(
          _origin, _request_path, loc, _remaining_redirects)
        | let next: _FollowRedirect =>
          LinkedJSONRequester._redirect(
            _creds, next.url, _receiver, next.remaining)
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
    if _done then return end
    _done = true
    _http.close()
    try
      let response = _collector.build()?
      if _status == 200 then
        match \exhaustive\ http_client.ResponseJSON(
          response)
        | let json: JSONValue =>
          _receiver.success(
            JSONNav(json), _link_header)
        | let _: JSONParseError =>
          _receiver.failure(InvalidJSON)
        end
      else
        let body_str =
          String.from_array(response.body)
        _receiver.failure(UnexpectedStatus(_status, consume body_str))
      end
    else
      _receiver.failure(InvalidHTTPResponse)
    end

  fun ref on_connection_failure(reason: ConnectionFailureReason) =>
    if _done then return end
    _done = true
    _receiver.failure(ConnectionFailed(reason))

  fun ref on_parse_error(err: http_client.ParseError) =>
    if _done then return end
    _done = true
    _http.close()
    _receiver.failure(InvalidHTTPResponse)

  fun ref on_closed() =>
    if _done then return end
    _done = true
    if _sent then
      _receiver.failure(ConnectionClosedEarly)
    else
      _receiver.failure(RequestNotSent)
    end

  be _fail(message: String) =>
    _receiver.failure(InvalidURL(message))
