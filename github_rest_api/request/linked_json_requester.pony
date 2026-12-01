use http_client = "http_client"
use "json"
use "net"
use uri = "uri"

actor LinkedJSONRequester
  is http_client.HTTPClientConnectionActor
  """
  Issues an HTTP GET request and delivers the JSON response and the `Link`
  header to a `LinkedResultReceiver`. Follows a 301 or 307 redirect when its
  `Location` is an absolute URL with the same origin (scheme, host, and port).
  The requester does not follow a redirect to a different origin; the receiver
  gets a failure with the redirect's status, an empty body, and a message that
  names the other origin.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector =
    http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: LinkedResultReceiver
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
    _connect(url)

  fun ref _connect(url: String) =>
    match \exhaustive\ uri.ParseURI(url)
    | let parsed: uri.URI val =>
      match \exhaustive\ parsed.authority
      | let auth: uri.URIAuthority =>
        _request_path = parsed.path
        match parsed.query
        | let q: String =>
          _request_path = _request_path + "?" + q
        end
        _origin = _ConnectionOrigin(auth)
        let ctx =
          match \exhaustive\ _creds.ssl_ctx
          | let c: SSLContext val => c
          | None => SSLContextFactory()
          end
        let config = http_client.ClientConnectionConfig
        _http =
          http_client.HTTPClientConnection.ssl(
            _creds.auth,
            ctx,
            auth.host,
            _origin.port,
            this,
            config)
      else
        _fail("Unable to parse URL: " + url)
      end
    | let _: uri.URIParseError val =>
      _fail("Unable to parse URL: " + url)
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
    Records the status and the `Link` header. On a 301 or 307 response with a
    `Location` header: if the `Location` names a different origin, reports a
    failure to the receiver; otherwise, starts a new request to that URL.
    """
    _status = response.status
    _link_header =
      match \exhaustive\ response.headers.get("link")
      | let h: String => h
      | None => ""
      end

    if (_status == 301) or (_status == 307) then
      match response.headers.get("location")
      | let loc: String =>
        _http.close()
        match \exhaustive\ _CrossOriginRedirect(_origin, loc)
        | let target: http_client.Origin =>
          _reported = true
          _receiver.failure(
            _status, "", "Refused redirect to a different origin: " +
              target.string())
        | None =>
          _redirected = true
          LinkedJSONRequester(_creds, loc, _receiver)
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
