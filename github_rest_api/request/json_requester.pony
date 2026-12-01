use http_client = "http_client"
use "json"
use "net"
use uri = "uri"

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
  (201), and PATCH (200) methods. GET requests follow a 301 or 307 redirect
  automatically when its `Location` is an absolute URL with the same origin
  (scheme, host, and port). The requester does not follow a redirect to a
  different origin; the receiver gets a failure with the redirect's status, an
  empty body, and a message that names the other origin. On success, the
  response body is parsed as JSON and delivered to the receiver; on failure, the
  receiver gets the status code, raw response body, and an error message.
  """
  var _http: http_client.HTTPClientConnection = http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector = http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: JSONRequesterResultReceiver
  let _method: http_client.Method
  let _expected_status: U16
  let _body: (String | None)
  var _request_path: String = ""
  var _redirected: Bool = false
  var _reported: Bool = false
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
    _connect(url)

  fun ref _connect(url: String) =>
    match \exhaustive\ uri.ParseURI(url)
    | let parsed: uri.URI val =>
      match \exhaustive\ parsed.authority
      | let auth: uri.URIAuthority =>
        _request_path = parsed.path
        match parsed.query
        | let q: String => _request_path = _request_path + "?" + q
        end
        _origin = _ConnectionOrigin(auth)
        let ctx = match \exhaustive\ _creds.ssl_ctx
        | let c: SSLContext val => c
        | None => SSLContextFactory()
        end
        let config = http_client.ClientConnectionConfig
        _http = http_client.HTTPClientConnection.ssl(
          _creds.auth, ctx, auth.host, _origin.port, this, config)
      else
        _fail("Unable to parse URL: " + url)
      end
    | let _: uri.URIParseError val =>
      _fail("Unable to parse URL: " + url)
    end

  fun ref _http_client_connection(): http_client.HTTPClientConnection =>
    _http

  fun ref on_connected() =>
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
    _http.send_request(request)

  fun ref on_response(response: http_client.Response val) =>
    _status = response.status
    if (_method is http_client.GET)
      and ((_status == 301) or (_status == 307))
    then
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
          JSONRequester.get(_creds, loc, _receiver)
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
    let msg = match \exhaustive\ reason
    | ConnectionFailedDNS => "DNS resolution failed"
    | ConnectionFailedTCP => "Unable to connect"
    | ConnectionFailedSSL => "SSL handshake failed"
    | ConnectionFailedTimeout => "Connection timed out"
    | ConnectionFailedTimerError => "Connect timer failed"
    end
    _receiver.failure(0, "", consume msg)

  fun ref on_parse_error(err: http_client.ParseError) =>
    if _redirected or _reported then return end
    _http.close()
    _receiver.failure(0, "", "HTTP parse error")

  be _fail(message: String) =>
    _receiver.failure(0, "", message)
