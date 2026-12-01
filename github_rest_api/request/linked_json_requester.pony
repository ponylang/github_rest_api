use http_client = "http_client"
use "json"
use "net"
use uri = "uri"

actor LinkedJSONRequester
  is http_client.HTTPClientConnectionActor
  """
  Issues an HTTP GET request and delivers the JSON response and the `Link`
  header to a `LinkedResultReceiver`. Follows 301 and 307 redirects.
  """
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector =
    http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: LinkedResultReceiver
  var _request_path: String = ""
  var _redirected: Bool = false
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
        let port =
          match \exhaustive\ auth.port
          | let p: U16 => p.string()
          | None => "443"
          end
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
            port,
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
    `Location` header, starts a new request to that URL.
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
        _redirected = true
        _http.close()
        LinkedJSONRequester(_creds, loc, _receiver)
        return
      end
    end

    _collector = http_client.ResponseCollector
    _collector.set_response(response)

  fun ref on_body_chunk(data: Array[U8] val) =>
    _collector.add_chunk(data)

  fun ref on_response_complete() =>
    if _redirected then return end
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
    _http.close()
    _receiver.failure(0, "", "HTTP parse error")

  be _fail(message: String) =>
    _receiver.failure(0, "", message)
