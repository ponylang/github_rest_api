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
  exceeds the 5-redirect limit, the requester stops and reports a failure with
  the redirect's status, an empty body, and an error message.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector =
    http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: LinkedResultReceiver
  let _remaining_redirects: USize
  var _request_path: String = ""
  var _redirected: Bool = false
  var _reported: Bool = false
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
      _fail(err.message)
    end

  fun ref _http_client_connection()
    : http_client.HTTPClientConnection
  =>
    _http

  fun ref on_connected() =>
    """
    Sends the GET request with the headers that every GitHub REST API request
    carries.
    """
    let hdrs = _GitHubRequestHeaders(_creds)
    let request =
      http_client.HTTPRequest(
        http_client.GET,
        _request_path,
        consume hdrs)
    _http.send_request(request)

  fun ref on_response(response: http_client.Response val) =>
    """
    Handles the HTTP response headers. On a 301, 302, 307, or 308 response with
    a `Location` header, resolves `Location` against the request URL and
    follows a valid same-origin redirect within the hop limit, or reports a
    failure to the receiver.
    """
    _status = response.status
    _link_header =
      match \exhaustive\ response.headers.get("link")
      | let h: String => h
      | None => ""
      end

    if _ShouldFollowRedirect(http_client.GET, _status) then
      match response.headers.get("location")
      | let loc: String =>
        _http.close()
        match \exhaustive\ _ResolveRedirect(
          _origin, _request_path, loc, _remaining_redirects)
        | let next: _FollowRedirect =>
          _redirected = true
          LinkedJSONRequester._redirect(
            _creds, next.url, _receiver, next.remaining)
        | let refused: _RedirectRefused =>
          _reported = true
          _receiver.failure(_status, "", refused.message)
        end
        return
      end
    end

    _collector = http_client.ResponseCollector
    _collector.set_response(response)

  fun ref on_body_chunk(data: Array[U8] val) =>
    _collector.add_chunk(data)

  fun ref on_response_complete() =>
    if _redirected or _reported then return end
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
          _receiver.failure(
            _status, "", "Failed to parse response")
        end
      else
        let body_str =
          String.from_array(response.body)
        _receiver.failure(
          _status, consume body_str, "")
      end
    else
      _receiver.failure(
        0, "", "Failed to build response")
    end

  fun ref on_connection_failure(
    reason: ConnectionFailureReason)
  =>
    let msg =
      match \exhaustive\ reason
      | ConnectionFailedDNS =>
        "DNS resolution failed"
      | ConnectionFailedTCP =>
        "Unable to connect"
      | ConnectionFailedSSL =>
        "SSL handshake failed"
      | ConnectionFailedTimeout =>
        "Connection timed out"
      | ConnectionFailedTimerError =>
        "Connect timer failed"
      end
    _receiver.failure(0, "", consume msg)

  fun ref on_parse_error(err: http_client.ParseError) =>
    if _redirected or _reported then return end
    _http.close()
    _receiver.failure(0, "", "HTTP parse error")

  be _fail(message: String) =>
    _receiver.failure(0, "", message)
