use "files"
use http_client = "http_client"
use "json"
use "net"
use "pony_test"
use "time"

primitive \nodoc\ _TestServerSSLContext
  """
  A server SSL context from the self-signed test certificates in assets/, with
  verification off on both sides, as the parent package's tests use.
  """
  fun apply(h: TestHelper): SSLContext val ? =>
    let file_auth = FileAuth(h.env.root)
    recover val
      SSLContext
        .> set_authority(FilePath(file_auth, "assets/cert.pem"))?
        .> set_cert(
          FilePath(file_auth, "assets/cert.pem"),
          FilePath(file_auth, "assets/key.pem"))?
        .> set_client_verify(false)
        .> set_server_verify(false)
    end

actor \nodoc\ _TrickleTLSListener is TCPListenerActor
  """
  An HTTPS server that completes the TLS handshake, reads a request, and
  sends one more response header byte every 200 ms. For POST /slow/upload,
  it completes a 201 response after 61 seconds. It leaves other responses
  incomplete. With `redirect_first`, it answers the first request with a
  same-origin 307 and completes the "hop request received" action when the
  redirected request arrives. With `refuse_connections`, it fails the test
  when a connection arrives. It listens on a free port and passes the URL to
  `start`.
  """
  var _tcp_listener: TCPListener = TCPListener.none()
  let _h: TestHelper
  let _sslctx: SSLContext val
  let _start: {(String)} val
  let _redirect_first: Bool
  let _refuse_connections: Bool
  let _connections: Array[_TrickleTLSConnection] =
    Array[_TrickleTLSConnection]

  new create(
    h: TestHelper,
    sslctx: SSLContext val,
    start: {(String)} val,
    redirect_first: Bool = false,
    refuse_connections: Bool = false)
  =>
    _h = h
    _sslctx = sslctx
    _start = start
    _redirect_first = redirect_first
    _refuse_connections = refuse_connections
    _tcp_listener =
      TCPListener(TCPListenAuth(h.env.root), _TestHost(), "0", this)

  fun ref _listener(): TCPListener =>
    _tcp_listener

  fun ref _on_accept(fd: U32): _TrickleTLSConnection =>
    if _refuse_connections then
      _h.fail("the request opened a connection")
    end
    let first = _connections.size() == 0
    let connection =
      _TrickleTLSConnection(
        _h,
        TCPServerAuth(_h.env.root),
        _sslctx,
        fd,
        _redirect_first and first,
        _redirect_first and (not first))
    _connections.push(connection)
    connection

  fun ref _on_listening() =>
    let port: String val = _tcp_listener.local_address().port().string()
    _start("https://" + _TestHost() + ":" + port + "/slow")

  fun ref _on_listen_failure() =>
    _h.fail("silent TLS listener failed to bind")
    _h.complete(false)

  fun ref _on_closed() =>
    for connection in _connections.values() do connection.dispose() end

actor \nodoc\ _TrickleTLSConnection
  is (TCPConnectionActor & ServerLifecycleEventReceiver)
  var _tcp_connection: TCPConnection = TCPConnection.none()
  let _h: TestHelper
  let _redirect: Bool
  let _report_hop: Bool
  var _finish_at: (U64 | None) = None
  var _finished: Bool = false
  var _buf: String ref = String
  let _timers: Timers = Timers

  new create(
    h: TestHelper,
    server_auth: TCPServerAuth,
    sslctx: SSLContext val,
    fd: U32,
    redirect: Bool,
    report_hop: Bool)
  =>
    _h = h
    _redirect = redirect
    _report_hop = report_hop
    _tcp_connection =
      TCPConnection.ssl_server(server_auth, sslctx, fd, this, this)

  fun ref _connection(): TCPConnection =>
    _tcp_connection

  fun ref _on_start_failure(reason: StartFailureReason) =>
    None

  fun ref _on_received(data: Array[U8] iso): ReadAction =>
    _buf.append(consume data)
    if _buf.contains("\r\n\r\n") then
      let upload = _buf.at("POST /slow/upload ")
      _buf.clear()
      if _redirect then
        _tcp_connection.send(
          "HTTP/1.1 307 Temporary Redirect\r\nLocation: /hop\r\n" +
            "Content-Length: 0\r\n\r\n")
      else
        if _report_hop then _h.complete_action("hop request received") end
        _start_trickle(upload)
      end
    end
    KeepReading

  fun ref _start_trickle(upload: Bool) =>
    if upload then
      _finish_at = Time.nanos() + 61_000_000_000
      _tcp_connection.send("HTTP/1.1 201 Created\r\nX-Slow: ")
    else
      _tcp_connection.send("HTTP/1.1 200 OK\r\nX-Slow: ")
    end
    _h.complete_action("response started")
    _timers(
      Timer(_TrickleNotify(this), 200_000_000, 200_000_000))

  be _drip() =>
    if _finished then return end
    match _finish_at
    | let finish: U64 if Time.nanos() >= finish =>
      _finished = true
      _timers.dispose()
      _tcp_connection.send("\r\nContent-Length: 2\r\n\r\n{}")
    else
      _tcp_connection.send("a")
    end

  fun ref _on_closed() =>
    _finished = true
    _timers.dispose()

class \nodoc\ iso _TrickleNotify is TimerNotify
  let _connection: _TrickleTLSConnection

  new iso create(connection: _TrickleTLSConnection) =>
    _connection = connection

  fun ref apply(timer: Timer, count: U64): Bool =>
    _connection._drip()
    true

actor \nodoc\ _SilentTCPListener is TCPListenerActor
  """
  A plain TCP server that accepts connections and never answers, so a TLS
  handshake against it stalls. It passes the URL to `start`.
  """
  var _tcp_listener: TCPListener = TCPListener.none()
  let _h: TestHelper
  let _start: {(String)} val
  let _servers: Array[_SilentServer] = Array[_SilentServer]

  new create(h: TestHelper, start: {(String)} val) =>
    _h = h
    _start = start
    _tcp_listener =
      TCPListener(TCPListenAuth(h.env.root), _TestHost(), "0", this)

  fun ref _listener(): TCPListener =>
    _tcp_listener

  fun ref _on_accept(fd: U32): _SilentServer =>
    let server = _SilentServer(fd, TCPServerAuth(_h.env.root))
    _servers.push(server)
    server

  fun ref _on_listening() =>
    let port: String val = _tcp_listener.local_address().port().string()
    _start("https://" + _TestHost() + ":" + port + "/x")

  fun ref _on_listen_failure() =>
    _h.fail("silent TCP listener failed to bind")
    _h.complete(false)

  fun ref _on_closed() =>
    for server in _servers.values() do server.dispose() end

primitive \nodoc\ _TestDeadlineSoon
  """
  A deadline one second from now.
  """
  fun apply(): U64 =>
    Time.nanos() + 1_000_000_000

actor \nodoc\ _TestDeadlineJSONReceiver
  is (JSONRequesterResultReceiver & _TestDeadlineGrace)
  """
  Completes the "timed out" action when the only result it gets, 300 ms
  after the first, is a `RequestTimedOut` failure.
  """
  let _h: TestHelper
  let _timers: Timers = Timers
  var _results: USize = 0
  var _timed_out: Bool = false

  new create(h: TestHelper) =>
    _h = h

  be success(json: JSONNav, creds: Credentials) =>
    _record(false, "success")

  be failure(err: RequestError) =>
    _record(err is RequestTimedOut, err.message())

  fun ref _record(timed_out: Bool, what: String) =>
    _results = _results + 1
    if _results == 1 then
      _timed_out = timed_out
      if not timed_out then _h.fail("expected RequestTimedOut, got " + what) end
      _timers(Timer(_TestGraceNotify(this), 300_000_000))
    else
      _h.fail("a second result arrived: " + what)
    end

  be _grace_over() =>
    _timers.dispose()
    if _timed_out and (_results == 1) then
      _h.complete_action("timed out")
    else
      _h.fail_action("timed out")
    end

actor \nodoc\ _TestDeadlineLinkedReceiver
  is (LinkedResultReceiver & _TestDeadlineGrace)
  """
  Completes the "timed out" action when the only result it gets, 300 ms
  after the first, is a `RequestTimedOut` failure.
  """
  let _h: TestHelper
  let _timers: Timers = Timers
  var _results: USize = 0
  var _timed_out: Bool = false

  new create(h: TestHelper) =>
    _h = h

  be success(json: JSONNav, link_header: String, creds: Credentials) =>
    _record(false, "success")

  be failure(err: RequestError) =>
    _record(err is RequestTimedOut, err.message())

  fun ref _record(timed_out: Bool, what: String) =>
    _results = _results + 1
    if _results == 1 then
      _timed_out = timed_out
      if not timed_out then _h.fail("expected RequestTimedOut, got " + what) end
      _timers(Timer(_TestGraceNotify(this), 300_000_000))
    else
      _h.fail("a second result arrived: " + what)
    end

  be _grace_over() =>
    _timers.dispose()
    if _timed_out and (_results == 1) then
      _h.complete_action("timed out")
    else
      _h.fail_action("timed out")
    end

actor \nodoc\ _TestDeadlineDeleteReceiver
  is (DeleteResultReceiver & _TestDeadlineGrace)
  """
  Completes the "timed out" action when the only result it gets, 300 ms
  after the first, is a `RequestTimedOut` failure.
  """
  let _h: TestHelper
  let _timers: Timers = Timers
  var _results: USize = 0
  var _timed_out: Bool = false

  new create(h: TestHelper) =>
    _h = h

  be success() =>
    _record(false, "success")

  be failure(err: RequestError) =>
    _record(err is RequestTimedOut, err.message())

  fun ref _record(timed_out: Bool, what: String) =>
    _results = _results + 1
    if _results == 1 then
      _timed_out = timed_out
      if not timed_out then _h.fail("expected RequestTimedOut, got " + what) end
      _timers(Timer(_TestGraceNotify(this), 300_000_000))
    else
      _h.fail("a second result arrived: " + what)
    end

  be _grace_over() =>
    _timers.dispose()
    if _timed_out and (_results == 1) then
      _h.complete_action("timed out")
    else
      _h.fail_action("timed out")
    end

actor \nodoc\ _TestDeadlineCheckReceiver
  is (CheckResultReceiver & _TestDeadlineGrace)
  """
  Completes the "timed out" action when the only result it gets, 300 ms
  after the first, is a `RequestTimedOut` failure.
  """
  let _h: TestHelper
  let _timers: Timers = Timers
  var _results: USize = 0
  var _timed_out: Bool = false

  new create(h: TestHelper) =>
    _h = h

  be success(value: Bool) =>
    _record(false, "success")

  be failure(err: RequestError) =>
    _record(err is RequestTimedOut, err.message())

  fun ref _record(timed_out: Bool, what: String) =>
    _results = _results + 1
    if _results == 1 then
      _timed_out = timed_out
      if not timed_out then _h.fail("expected RequestTimedOut, got " + what) end
      _timers(Timer(_TestGraceNotify(this), 300_000_000))
    else
      _h.fail("a second result arrived: " + what)
    end

  be _grace_over() =>
    _timers.dispose()
    if _timed_out and (_results == 1) then
      _h.complete_action("timed out")
    else
      _h.fail_action("timed out")
    end

class \nodoc\ iso _TestRequestDeadlineValue is UnitTest
  fun name(): String => "request/request-deadline/sixty-seconds"

  fun ref apply(h: TestHelper) =>
    h.assert_eq[U64](60_000_000_000, _RequestDeadline.nanos())

class \nodoc\ iso _TestBinaryRequestDeadline is UnitTest
  fun name(): String => "request/request-deadline/binary"

  fun ref apply(h: TestHelper) =>
    let duration: U64 = 300_000_000_000
    h.assert_eq[U64](duration, _RequestDeadline.binary_nanos())
    let earliest = Time.nanos() + duration
    let deadline = _RequestDeadline.binary_from_now()
    let latest = Time.nanos() + duration
    h.assert_true((deadline >= earliest) and (deadline <= latest))

class \nodoc\ iso _TestSlowBinaryPost is UnitTest
  """
  A binary POST can succeed after 60 seconds. Keep this test in the
  integration suite because it takes more than a minute.
  """
  fun name(): String => "integration/request/binary-post-past-sixty-seconds"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    h.expect_action("response started")
    h.expect_action("uploaded")
    h.long_test(90_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, h) =>
          let receiver = _SlowUploadReceiver(h, Time.nanos())
          JSONRequester.post_binary(creds, url + "/upload", [U8(1)], receiver)
        } val)
    h.dispose_when_done(listener)

actor \nodoc\ _SlowUploadReceiver is JSONRequesterResultReceiver
  let _h: TestHelper
  let _start: U64

  new create(h: TestHelper, start: U64) =>
    _start = start
    _h = h

  be success(json: JSONNav, creds: Credentials) =>
    _h.assert_true((Time.nanos() - _start) > 60_000_000_000)
    _h.complete_action("uploaded")

  be failure(err: RequestError) =>
    _h.fail(err.message())
    _h.fail_action("uploaded")

class \nodoc\ iso _TestRequestDeadlineRemaining is UnitTest
  fun name(): String => "request/request-deadline/remaining"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ _RequestDeadline.remaining(100, 40)
    | let left: U64 => h.assert_eq[U64](60, left)
    | None => h.fail("time is left before the deadline")
    end
    h.assert_true(_RequestDeadline.remaining(100, 100) is None)
    h.assert_true(_RequestDeadline.remaining(100, 101) is None)
    h.assert_true(_RequestDeadline.remaining(0, U64.max_value()) is None)

class \nodoc\ iso _TestJSONRequesterDeadline is UnitTest
  """
  A server that keeps sending part of a response makes the request fail with
  `RequestTimedOut` when the deadline passes: incoming data does not extend
  the deadline.
  """
  fun name(): String => "request/request-deadline/json-requester"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineJSONReceiver(h)
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          JSONRequester._redirect(
            creds,
            url,
            http_client.GET,
            200,
            None,
            receiver,
            0,
            _TestDeadlineSoon())
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestLinkedRequesterDeadline is UnitTest
  """
  A server that keeps sending part of a response makes the request fail with
  `RequestTimedOut` when the deadline passes: incoming data does not extend
  the deadline.
  """
  fun name(): String => "request/request-deadline/linked-requester"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineLinkedReceiver(h)
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          LinkedJSONRequester._redirect(
            creds, url, receiver, 0, _TestDeadlineSoon())
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestNoContentRequesterDeadline is UnitTest
  """
  A server that keeps sending part of a response makes the request fail with
  `RequestTimedOut` when the deadline passes: incoming data does not extend
  the deadline.
  """
  fun name(): String => "request/request-deadline/no-content-requester"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineDeleteReceiver(h)
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          NoContentRequester._redirect(
            creds,
            url,
            http_client.DELETE,
            204,
            None,
            receiver,
            0,
            _TestDeadlineSoon())
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestCheckRequesterDeadline is UnitTest
  """
  A server that keeps sending part of a response makes the request fail with
  `RequestTimedOut` when the deadline passes: incoming data does not extend
  the deadline.
  """
  fun name(): String => "request/request-deadline/check-requester"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineCheckReceiver(h)
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          CheckRequester._redirect(
            creds, url, receiver, 0, _TestDeadlineSoon())
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestJSONRequesterDeadlineAcrossRedirect is UnitTest
  """
  A redirect hop keeps the time left on the deadline instead of starting a
  new 60 seconds, so the request still fails after about one second.
  """
  fun name(): String =>
    "request/request-deadline/json-requester-across-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineJSONReceiver(h)
    h.expect_action("hop request received")
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          JSONRequester._redirect(
            creds,
            url,
            http_client.GET,
            200,
            None,
            receiver,
            1,
            _TestDeadlineSoon())
        } val where redirect_first = true)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestLinkedRequesterDeadlineAcrossRedirect is UnitTest
  """
  A redirect hop keeps the time left on the deadline instead of starting a
  new 60 seconds, so the request still fails after about one second.
  """
  fun name(): String =>
    "request/request-deadline/linked-requester-across-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineLinkedReceiver(h)
    h.expect_action("hop request received")
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          LinkedJSONRequester._redirect(
            creds, url, receiver, 1, _TestDeadlineSoon())
        } val where redirect_first = true)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestNoContentRequesterDeadlineAcrossRedirect is UnitTest
  """
  A redirect hop keeps the time left on the deadline instead of starting a
  new 60 seconds, so the request still fails after about one second.
  """
  fun name(): String =>
    "request/request-deadline/no-content-requester-across-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineDeleteReceiver(h)
    h.expect_action("hop request received")
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          NoContentRequester._redirect(
            creds,
            url,
            http_client.DELETE,
            204,
            None,
            receiver,
            1,
            _TestDeadlineSoon())
        } val where redirect_first = true)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestCheckRequesterDeadlineAcrossRedirect is UnitTest
  """
  A redirect hop keeps the time left on the deadline instead of starting a
  new 60 seconds, so the request still fails after about one second.
  """
  fun name(): String =>
    "request/request-deadline/check-requester-across-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineCheckReceiver(h)
    h.expect_action("hop request received")
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          CheckRequester._redirect(
            creds, url, receiver, 1, _TestDeadlineSoon())
        } val where redirect_first = true)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestRequestDeadlineDuringHandshake is UnitTest
  """
  The deadline also covers the TLS handshake: against a server that never
  answers the handshake, the request fails with `RequestTimedOut`, not a
  connect timeout.
  """
  fun name(): String => "request/request-deadline/during-handshake"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineJSONReceiver(h)
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _SilentTCPListener(
        h,
        {(url: String)(creds, receiver) =>
          JSONRequester._redirect(
            creds,
            url,
            http_client.GET,
            200,
            None,
            receiver,
            0,
            _TestDeadlineSoon())
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestRequestDeadlineAlreadyPassed is UnitTest
  """
  A request whose deadline has already passed fails without opening a
  connection.
  """
  fun name(): String => "request/request-deadline/already-passed"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestDeadlineJSONReceiver(h)
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(creds, receiver) =>
          JSONRequester._redirect(
            creds, url, http_client.GET, 200, None, receiver, 0, 0)
        } val
        where refuse_connections = true)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestClosedFailure is UnitTest
  """
  A closed connection gives `RequestTimedOut` once the deadline has passed,
  and otherwise `ConnectionClosedEarly` or `RequestNotSent` according to
  whether the client accepted the request.
  """
  fun name(): String => "request/request-deadline/closed-failure"

  fun ref apply(h: TestHelper) =>
    h.assert_true(_ClosedFailure(100, 100, true) is RequestTimedOut)
    h.assert_true(_ClosedFailure(100, 150, false) is RequestTimedOut)
    h.assert_true(_ClosedFailure(100, 99, true) is ConnectionClosedEarly)
    h.assert_true(_ClosedFailure(100, 99, false) is RequestNotSent)
