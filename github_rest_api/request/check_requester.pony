use http_client = "http_client"
use "promises"
use "net"

interface tag CheckResultReceiver
  """
  Receives the result of an HTTP status check where 204 means true and 404
  means false. Used for endpoints like "is this gist starred?" that indicate
  their answer via status code rather than a response body.
  """
  be success(value: Bool)
  be failure(status: U16, response_body: String, message: String)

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

  be failure(status: U16, response_body: String, message: String) =>
    _p(RequestError(status, response_body, message))

actor CheckRequester is http_client.HTTPClientConnectionActor
  """
  Issues an HTTP GET request and interprets the status code as a boolean: 204
  means true, 404 means false, and any other status is treated as a failure.
  Used for GitHub API endpoints that answer yes/no questions via status codes
  (e.g., checking whether a gist is starred).
  """
  var _http: http_client.HTTPClientConnection = http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector = http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: CheckResultReceiver
  var _request_path: String = ""
  var _done: Bool = false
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
    _connect(url)

  fun ref _connect(url: String) =>
    match \exhaustive\ _OpenConnection(_creds, url, this)
    | let conn: _OpenedConnection =>
      _http = conn.http
      _request_path = conn.request_path
    | let err: _InvalidRequestURL =>
      _done = true
      _fail(err.message)
    end

  fun ref _http_client_connection(): http_client.HTTPClientConnection =>
    _http

  fun ref on_connected() =>
    if _done then return end
    let hdrs = _GitHubRequestHeaders(_creds)
    let request = http_client.HTTPRequest(
      http_client.GET,
      _request_path,
      consume hdrs)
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
    _collector = http_client.ResponseCollector
    _collector.set_response(response)

  fun ref on_body_chunk(data: Array[U8] val) =>
    if _done then return end
    _collector.add_chunk(data)

  fun ref on_response_complete() =>
    if _done then return end
    _done = true
    _http.close()
    if _status == 204 then
      _receiver.success(true)
    elseif _status == 404 then
      _receiver.success(false)
    else
      try
        let response = _collector.build()?
        let body_str = String.from_array(response.body)
        _receiver.failure(_status, consume body_str, "")
      else
        _receiver.failure(_status, "", "")
      end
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
