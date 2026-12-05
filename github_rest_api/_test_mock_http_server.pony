use "files"
use "net"
use "pony_test"
use req = "request"

primitive \nodoc\ _TestHost
  """
  Returns a host address suitable for loopback connections. Uses 127.0.0.2 on
  Linux to work around the WSL2 mirrored networking bug where connections to
  127.0.0.1 on unoccupied ports hang instead of getting connection refused.
  """
  fun apply(): String =>
    ifdef linux then "127.0.0.2" else "localhost" end

primitive \nodoc\ _TestSSLContext
  """
  Creates an SSL context from the self-signed test certificates in assets/.
  Both client and server verification are disabled so the self-signed certs
  are accepted without a trusted CA chain.
  """
  fun apply(h: TestHelper): SSLContext val ? =>
    let file_auth = FileAuth(h.env.root)
    recover val
      SSLContext
        .> set_authority(
          FilePath(file_auth, "assets/cert.pem"))?
        .> set_cert(
          FilePath(file_auth, "assets/cert.pem"),
          FilePath(file_auth, "assets/key.pem"))?
        .> set_client_verify(false)
        .> set_server_verify(false)
    end

// Type aliases can't carry annotations; the underscore prefix keeps it
// package-private.
type _Responder is {(String): String} val

primitive \nodoc\ _TestRequestLineResponder
  """
  Answers every request with status 418 and the request line, without its
  CRLF, as the body. Every requester reports a 418 as a `RequestError` that
  carries the status and body, so a test can read the method and request
  target that a fetch sent from the error the fetch returns.
  """
  fun apply(): _Responder =>
    {(request: String): String =>
      let line_end = try request.find("\r\n")? else request.size().isize() end
      let line: String val = request.substring(0, line_end)
      "HTTP/1.1 418 I'm a teapot\r\n" +
        "Content-Length: " + line.size().string() + "\r\n" +
        "\r\n" +
        line
    } val

primitive \nodoc\ _TestRequestBodyResponder
  """
  Answers every request with status 418 and the request body, everything
  after the blank line that ends the headers, as the body. A request with no
  blank line gets an empty body.
  """
  fun apply(): _Responder =>
    {(request: String): String =>
      let body: String val =
        try
          request.substring(request.find("\r\n\r\n")? + 4)
        else
          ""
        end
      "HTTP/1.1 418 I'm a teapot\r\n" +
        "Content-Length: " + body.size().string() + "\r\n" +
        "\r\n" +
        body
    } val

primitive \nodoc\ _TestCheck418Body[A: Any val]
  """
  Returns true when `result` is a `RequestError` with status 418 and body
  `expected`. Otherwise fails and completes the test, and returns false.
  """
  fun apply(
    h: TestHelper,
    result: (A | req.RequestError),
    expected: String)
    : Bool
  =>
    match \exhaustive\ result
    | let e: req.UnexpectedStatus
      if (e.status() == 418) and (e.response_body() == expected)
    =>
      true
    | let e: req.UnexpectedStatus =>
      h.fail(
        "expected 418 with \"" + expected + "\", got status " +
          e.status().string() + ", body \"" + e.response_body() + "\"")
      h.complete(false)
      false
    | let e: req.RequestError =>
      h.fail("expected 418 with \"" + expected + "\", got: " + e.message())
      h.complete(false)
      false
    | let _: A =>
      h.fail("fetch succeeded against a 418 response")
      h.complete(false)
      false
    end

actor \nodoc\ _MockHTTPListener is TCPListenerActor
  """
  A mock HTTPS server for testing request actors. Listens on a fixed port
  with SSL, accepts connections, and dispatches them to _MockHTTPConnection
  actors that call the provided responder function and send any non-empty
  response. When `close_after_response` is true, each connection closes
  immediately after calling the responder. Fails the test immediately when
  the listener cannot bind.
  """
  var _tcp_listener: TCPListener = TCPListener.none()
  let _h: TestHelper
  let _host: String
  let _port: String
  let _server_auth: TCPServerAuth
  let _sslctx: SSLContext val
  let _responder: _Responder
  let _on_listening_cb: {()} val
  let _close_after_response: Bool

  new create(h: TestHelper,
    port: String,
    sslctx: SSLContext val,
    responder: _Responder,
    on_listening_cb: {()} val,
    close_after_response: Bool = false)
  =>
    _h = h
    _host = _TestHost()
    _port = port
    _server_auth = TCPServerAuth(h.env.root)
    _sslctx = sslctx
    _responder = responder
    _on_listening_cb = on_listening_cb
    _close_after_response = close_after_response
    _tcp_listener =
      TCPListener(
        TCPListenAuth(h.env.root),
        _host,
        _port,
        this)

  fun ref _listener(): TCPListener =>
    _tcp_listener

  fun ref _on_accept(fd: U32): _MockHTTPConnection =>
    _MockHTTPConnection(
      _server_auth, _sslctx, fd, _responder, _close_after_response)

  fun ref _on_listening() =>
    _on_listening_cb()

  fun ref _on_listen_failure() =>
    _h.fail("Mock HTTPS listener failed to bind " + _host + ":" + _port)
    _h.complete(false)

actor \nodoc\ _MockHTTPConnection
  is (TCPConnectionActor & ServerLifecycleEventReceiver)
  """
  Handles a single accepted SSL connection. Buffers incoming data until a
  complete HTTP request (headers terminated by `\r\n\r\n` plus any
  `Content-Length` body bytes) arrives, then calls the responder to generate a
  response and sends it back when non-empty. When `close_after_response` is
  true, closes the connection immediately after calling the responder.
  """
  var _tcp_connection: TCPConnection = TCPConnection.none()
  let _responder: _Responder
  let _close_after_response: Bool
  var _buf: String ref = String

  new create(server_auth: TCPServerAuth,
    sslctx: SSLContext val,
    fd: U32,
    responder: _Responder,
    close_after_response: Bool = false)
  =>
    _responder = responder
    _close_after_response = close_after_response
    _tcp_connection =
      TCPConnection.ssl_server(
        server_auth,
        sslctx,
        fd,
        this,
        this)

  fun ref _connection(): TCPConnection =>
    _tcp_connection

  fun ref _on_start_failure(reason: StartFailureReason) =>
    None

  fun ref _on_received(data: Array[U8] iso): ReadAction =>
    _buf.append(consume data)
    while true do
      try
        let header_end = _buf.find("\r\n\r\n")?
        let body_start = header_end.usize() + 4
        let content_length =
          _parse_content_length(_buf.substring(0, header_end))
        let total = body_start.add_partial(content_length)?
        if (total > ISize.max_value().usize()) or (_buf.size() < total) then
          break
        end
        let request: String val = _buf.substring(0, total.isize())
        _buf.cut_in_place(0, total.isize())
        let response = _responder(request)
        if response.size() > 0 then
          _tcp_connection.send(response)
        end
        if _close_after_response then
          _tcp_connection.close()
          break
        end
      else
        break
      end
    end
    KeepReading

  fun _parse_content_length(headers: String val): USize =>
    for line in headers.split_by("\r\n").values() do
      let lower = line.lower()
      if lower.at("content-length:", 0) then
        let value = line.substring(15)
        value.strip()
        try return value.usize()? end
      end
    end
    0

class \nodoc\ iso _TestMockHTTPListenerBindFailure is UnitTest
  fun name(): String =>
    "mock-http-server/bind-failure"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let sub_env =
      Env.create(
        h.env.root,
        h.env.input,
        h.env.out,
        h.env.err,
        recover val ["test"] end,
        h.env.vars,
        {(code: I32) => None })
    PonyTest(sub_env, _TestBindFailureList, _TestBindFailureReporter(h))

primitive \nodoc\ _TestBindFailureList is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestBindFailureInner)

class \nodoc\ iso _TestBindFailureInner is UnitTest
  fun name(): String =>
    "mock-http-server/bind-failure/inner"

  fun ref apply(inner_h: TestHelper) =>
    inner_h.long_test(2_000_000_000)
    let sslctx = recover val SSLContext end
    // getaddrinfo rejects an unknown service name on all platforms.
    let listener =
      _MockHTTPListener(
        inner_h,
        "invalid-port",
        sslctx,
        {(request: String): String => "" } val,
        {()(inner_h) =>
          inner_h.fail("Mock listener unexpectedly bound invalid-port")
          inner_h.complete(false)
        } val)
    inner_h.dispose_when_done(listener)

actor \nodoc\ _TestBindFailureReporter is TestReporter
  let _h: TestHelper

  new create(h: TestHelper) =>
    _h = h

  be test_started(name: String) =>
    None

  be test_complete(result: TestResult val) =>
    None

  be testing_complete(results: Array[TestResult val] val) =>
    _h.assert_eq[USize](1, results.size())
    try
      let r = results(0)?
      _h.assert_false(r.passed)
      _h.assert_eq[USize](2, r.log.size())
      _h.assert_eq[String](
        "Mock HTTPS listener failed to bind " + _TestHost() + ":invalid-port",
        r.log(0)?)
      _h.assert_eq[String]("Complete(false) called", r.log(1)?)
      _h.complete(true)
    else
      _h.fail("Missing test result or log entries")
      _h.complete(false)
    end
