use http_client = "http_client"
use "promises"
use "net"

interface tag DeleteResultReceiver
  """
  Receives the result of an HTTP request that expects no response body (204 No
  Content). Used for DELETE and PUT operations like deleting a label or starring
  a gist.
  """
  be success()
  be failure(status: U16, response_body: String, message: String)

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

  be failure(status: U16, response_body: String, message: String) =>
    _p(RequestError(status, response_body, message))

primitive Deleted
  """
  Marker type indicating a successful deletion or no-content operation.
  """

actor NoContentRequester is http_client.HTTPClientConnectionActor
  """
  Issues an HTTP request that expects a 204 No Content response. Supports
  DELETE and PUT methods. Follows up to 5 same-origin 307 or 308 redirects,
  resending the same method and resolving relative `Location` values against
  the request URL. Does not follow 301, 302, or 303 responses and reports them
  as failures. If a redirect crosses origins, has an invalid `Location`, or
  exceeds the 5-redirect limit, the requester stops and reports a failure with
  the redirect's status, an empty body, and an error message. On success, calls
  `receiver.success()`; on any other status or connection failure, calls
  `receiver.failure()` with details.
  """
  var _http: http_client.HTTPClientConnection = http_client.HTTPClientConnection.none()
  var _collector: http_client.ResponseCollector = http_client.ResponseCollector
  let _creds: Credentials
  let _receiver: DeleteResultReceiver
  let _method: http_client.Method
  let _remaining_redirects: USize
  var _request_path: String = ""
  var _done: Bool = false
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
    _remaining_redirects = _MaxRedirects()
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
    _remaining_redirects = _MaxRedirects()
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    method: http_client.Method,
    receiver: DeleteResultReceiver,
    remaining_redirects: USize)
  =>
    _creds = creds
    _receiver = receiver
    _method = method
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

  fun ref _http_client_connection(): http_client.HTTPClientConnection =>
    _http

  fun ref on_connected() =>
    if _done then return end
    let hdrs = _GitHubRequestHeaders(_creds)
    hdrs.set("Content-Length", "0")
    let request = http_client.HTTPRequest(
      _method,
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
    if _ShouldFollowRedirect(_method, _status) then
      match response.headers.get("location")
      | let loc: String =>
        _done = true
        _http.close()
        match \exhaustive\ _ResolveRedirect(
          _origin, _request_path, loc, _remaining_redirects)
        | let next: _FollowRedirect =>
          NoContentRequester._redirect(
            _creds, next.url, _method, _receiver, next.remaining)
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
    if _status == 204 then
      _receiver.success()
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
