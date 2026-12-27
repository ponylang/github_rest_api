use "files"
use http_client = "http_client"
use "net"
use "promises"
use "time"

type DownloadResult is (USize | RequestError | DownloadWriteFailed)
  """
  The number of bytes in the completed file, a request failure or a file
  failure. Discard the destination on failure. It can contain partial data.
  """

primitive DownloadWriteFailed
  """
  The destination was unsuitable or a file operation failed.
  """
  fun message(): String =>
    """
    Describes the failure without including the local path.
    """
    "Unable to write the download to the destination file"

primitive _DownloadRedirect
  """
  A release asset can redirect to GitHub's download host. Never include
  the target in an error. Its query can contain a signature.
  """
  fun apply(
    origin: http_client.Origin,
    path: String,
    location: String,
    remaining: USize)
    : (_FollowRedirect | _RedirectDenied)
  =>
    if remaining == 0 then return _RedirectDenied("Too many redirects") end
    match _ResolveRedirect(origin, path, location, remaining)
    | let next: _FollowRedirect => return next
    end
    match _ParseRequestURL(location)
    | let target: _RequestTarget =>
      let host = target.origin.host.lower()
      if (host == "release-assets.githubusercontent.com") and
        (target.origin.port == "443")
      then
        return _FollowRedirect(location, remaining - 1)
      end
    end
    _RedirectDenied("Refused asset download redirect")

actor BinaryRequester is
  (http_client.HTTPClientConnectionActor & _DeadlineTarget)
  """
  Downloads release asset bytes to a file. Supply a trusted HTTPS URL.
  Only the initial request sends the bearer token. The requester follows
  up to five 301, 302, 307 or 308 redirects on the same origin or to
  https://release-assets.githubusercontent.com on port 443. All requests
  use the same TLS context, including any client certificate.

  A download has 300 seconds across all hops. Synchronous file operations
  can delay notification. A file can contain at most 2 GiB. An error body
  can contain at most 10 MiB. After a redirect, the requester omits error
  bodies because they can include the signed download URL.
  """
  let _creds: Credentials
  let _result: Promise[DownloadResult]
  let _deadline: U64
  let _remaining: USize
  let _timers: Timers = Timers
  var _file: (File iso | None)
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  var _origin: http_client.Origin = http_client.Origin(true, "", "443")
  var _path: String = ""
  var _opened: Bool = false
  var _done: Bool = false
  var _sent: Bool = false
  var _status: U16 = 0
  var _bytes: USize = 0
  embed _errors: http_client.ResponseCollector = http_client.ResponseCollector

  new get(
    creds: Credentials,
    url: String,
    destination: File iso,
    result: Promise[DownloadResult])
  =>
    """
    Send a GET with `Accept: application/octet-stream`. Pass a fresh,
    empty, writable regular file at position zero with no queued writes.
    Its path needs the `FileStat` and `FileSeek` capabilities. Give
    the requester exclusive access. It closes the file on every outcome.
    """
    _creds = creds
    _result = result
    _deadline = _RequestDeadline.binary_from_now()
    _remaining = _MaxRedirects()
    let regular = try destination.info()?.file else false end
    let ready = regular and destination.valid() and destination.writeable and
      destination.path.caps(FileSeek) and destination.flush() and
      (destination.size() == 0) and
      (destination.position() == 0) and (destination.errno() is FileOK)
    _file = consume destination
    if not ready then
      _finish(DownloadWriteFailed)
      return
    end
    _connect(url)

  new _redirect(
    creds: Credentials,
    url: String,
    destination: File iso,
    result: Promise[DownloadResult],
    remaining: USize,
    deadline: U64)
  =>
    _creds = creds
    _result = result
    _deadline = deadline
    _remaining = remaining
    _file = consume destination
    _connect(url)

  fun ref _connect(url: String) =>
    if Time.nanos() >= _deadline then
      _finish(RequestTimedOut)
      return
    end
    let config =
      http_client.ClientConnectionConfig(
        where max_body_size' = _DownloadLimit.file(),
        connection_timeout' =
          _DefaultClientConnectionConfig().connection_timeout)
    match \exhaustive\ _OpenConnection(_creds, url, this, config)
    | let conn: _OpenedConnection =>
      _http = conn.http
      _opened = true
      _path = conn.request_path
      _origin = conn.origin
      match \exhaustive\ _RequestDeadline.remaining(_deadline, Time.nanos())
      | let left: U64 => _timers(Timer(_DeadlineNotify(this), left))
      | None => _finish(RequestTimedOut)
      end
    | let err: _InvalidRequestURL => _finish(InvalidURL(err.message))
    end

  fun ref _http_client_connection(): http_client.HTTPClientConnection =>
    _http

  be _deadline_reached() =>
    _finish(RequestTimedOut)

  fun ref on_connected() =>
    """
    Send the binary GET request.
    """
    if _done then return end
    let headers = _GitHubRequestHeaders(_creds)
    headers.set("Accept", "application/octet-stream")
    let request =
      http_client.HTTPRequest(
        http_client.GET, _path, consume headers, None)
    match \exhaustive\ _http.send_request(request)
    | http_client.SendRequestOK => _sent = true
    | let _: (http_client.ConnectionClosed | http_client.ResponsePending) =>
      _finish(RequestNotSent)
    end

  fun ref on_response(response: http_client.Response val) =>
    """
    Follow an allowed redirect or select how to handle the body.
    """
    if _done then return end
    _status = response.status
    if _ShouldFollowRedirect(http_client.GET, _status) then
      match response.headers.get("location")
      | let location: String =>
        match \exhaustive\ _DownloadRedirect(
          _origin, _path, location, _remaining)
        | let next: _FollowRedirect =>
          _stop()
          let creds = Credentials(_creds.auth, None, _creds._resolved_ssl_ctx())
          match _file = None
          | let file: File iso =>
            BinaryRequester._redirect(
              creds, next.url, consume file, _result, next.remaining, _deadline)
          else
            _result(DownloadWriteFailed)
          end
        | let denied: _RedirectDenied =>
          _finish(RedirectRefused(_status, denied.message))
        end
        return
      end
    end
    if _status != 200 then _errors.set_response(response) end

  fun ref on_body_chunk(data: Array[U8] val) =>
    """
    Write file bytes or collect a bounded error response.
    """
    if _done then return end
    if Time.nanos() >= _deadline then
      _finish(RequestTimedOut)
      return
    end
    if not _DownloadLimit.fits(_status, _bytes, data.size()) then
      _finish(InvalidHTTPResponse)
      return
    end
    if _status == 200 then
      match _file = None
      | let file: File iso =>
        let written = file.write(data)
        _file = consume file
        if not written then
          _finish(DownloadWriteFailed)
          return
        end
      else
        _finish(DownloadWriteFailed)
        return
      end
    else
      _errors.add_chunk(data)
    end
    _bytes = _bytes + data.size()

  fun ref on_response_complete() =>
    """
    Close the file and deliver the result.
    """
    if _done then return end
    if _status == 200 then
      _finish(_bytes)
    else
      try
        let failure = _StatusFailure(_errors.build()?, Time.seconds())
        if _remaining == _MaxRedirects() then
          _finish(failure)
        else
          match \exhaustive\ failure
          | let rate: RateLimited =>
            _finish(RateLimited(_status, "", rate.retry_at()))
          | let _: UnexpectedStatus => _finish(UnexpectedStatus(_status, ""))
          end
        end
      else
        _finish(InvalidHTTPResponse)
      end
    end

  fun ref on_connection_failure(reason: ConnectionFailureReason) =>
    """
    Report a connection failure.
    """
    _finish(ConnectionFailed(reason))

  fun ref on_parse_error(err: http_client.ParseError) =>
    """
    Report an invalid HTTP response.
    """
    _finish(InvalidHTTPResponse)

  fun ref on_closed() =>
    """
    Report a premature close unless this hop has finished.
    """
    _finish(_ClosedFailure(_deadline, Time.nanos(), _sent))

  fun ref _stop() =>
    _done = true
    _timers.dispose()
    // Closing the placeholder from HTTPClientConnection.none() is invalid.
    if _opened then _http.close() end

  fun ref _finish(result: DownloadResult) =>
    if _done then return end
    _stop()
    let complete =
      match _file = None
      | let file: File iso =>
        let full =
          match result
          | let size: USize => file.valid() and (file.size() == size)
          else false
          end
        file.dispose()
        full and (file.errno() is FileOK)
      else
        false
      end
    match result
    | let size: USize =>
      _result(_DownloadCompletion(size, complete, _deadline, Time.nanos()))
    else
      _result(result)
    end

primitive _DownloadLimit
  fun file(): USize => 2_147_483_648

  fun fits(status: U16, received: USize, incoming: USize): Bool =>
    let limit: USize = if status == 200 then file() else 10_485_760 end
    (received <= limit) and (incoming <= (limit - received))

primitive _DownloadCompletion
  """
  A file write or close can delay the timer message. Check the clock
  after the file closes before reporting success.
  """
  fun apply(size: USize, complete: Bool, deadline: U64, now: U64)
    : (USize | DownloadWriteFailed | RequestTimedOut)
  =>
    if now >= deadline then
      RequestTimedOut
    elseif complete then
      size
    else
      DownloadWriteFailed
    end
