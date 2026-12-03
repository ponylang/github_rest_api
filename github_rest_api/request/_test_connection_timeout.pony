use ct = "constrained_types"
use http_client = "http_client"
use "net"
use "pony_test"

primitive \nodoc\ ConnectionTimeoutTests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestDefaultConnectionTimeout)
    test(_TestConnectionTimeoutStalledHandshake)

class \nodoc\ iso _TestDefaultConnectionTimeout is UnitTest
  fun name(): String => "request/connection-timeout/default"

  fun ref apply(h: TestHelper) =>
    let config = _DefaultClientConnectionConfig()
    match \exhaustive\ config.connection_timeout
    | let t: ConnectionTimeout =>
      h.assert_eq[U64](30_000, t())
    | None =>
      h.fail("The default config has no connection timeout")
    end
    match \exhaustive\ config.idle_timeout
    | let t: IdleTimeout =>
      h.assert_eq[U64](60_000, t())
    | None =>
      h.fail("The default config has no idle timeout")
    end

class \nodoc\ iso _TestConnectionTimeoutStalledHandshake is UnitTest
  """
  A plain TCP server accepts the connection and never answers the TLS
  ClientHello, so the handshake stalls until the connection timeout fires. The
  test also requires the server to accept the connection, so the timeout
  comes from the stalled handshake and not from a TCP connect that never
  reached the server.
  """
  fun name(): String => "request/connection-timeout/stalled-handshake"

  fun ref apply(h: TestHelper) =>
    h.expect_action("accepted")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    h.dispose_when_done(_StalledHandshakeListener(h))

primitive \nodoc\ _TestHost
  """
  The loopback host that the parent package's tests use: 127.0.0.2 on Linux,
  localhost elsewhere.
  """
  fun apply(): String =>
    ifdef linux then "127.0.0.2" else "localhost" end

actor \nodoc\ _StalledHandshakeListener is TCPListenerActor
  var _tcp_listener: TCPListener = TCPListener.none()
  let _h: TestHelper
  var _client: (_StalledHandshakeClient | None) = None
  let _servers: Array[_SilentServer] = Array[_SilentServer]

  new create(h: TestHelper) =>
    _h = h
    _tcp_listener =
      TCPListener(TCPListenAuth(_h.env.root), _TestHost(), "0", this)

  fun ref _listener(): TCPListener =>
    _tcp_listener

  fun ref _on_accept(fd: U32): _SilentServer =>
    _h.complete_action("accepted")
    let server = _SilentServer(fd, TCPServerAuth(_h.env.root))
    _servers.push(server)
    server

  fun ref _on_listening() =>
    let port: String val = _tcp_listener.local_address().port().string()
    _client = _StalledHandshakeClient(_h, _TestHost(), port)

  fun ref _on_listen_failure() =>
    _h.fail("Unable to open the stalled-handshake listener")
    _h.complete(false)

  fun ref _on_closed() =>
    try (_client as _StalledHandshakeClient).dispose() end
    for server in _servers.values() do server.dispose() end

actor \nodoc\ _StalledHandshakeClient is http_client.HTTPClientConnectionActor
  var _http: http_client.HTTPClientConnection =
    http_client.HTTPClientConnection.none()
  let _h: TestHelper

  new create(h: TestHelper, host: String, port: String) =>
    _h = h
    let config =
      match \exhaustive\ MakeConnectionTimeout(200)
      | let t: ConnectionTimeout =>
        http_client.ClientConnectionConfig(where connection_timeout' = t)
      | let _: ct.ValidationFailure =>
        _h.fail("MakeConnectionTimeout(200) should succeed")
        _h.complete(false)
        return
      end
    let creds = Credentials(TCPConnectAuth(_h.env.root))
    let url: String val = "https://" + host + ":" + port + "/x"
    match \exhaustive\ _OpenConnection(creds, url, this, config)
    | let opened: _OpenedConnection =>
      _http = opened.http
    | let err: _InvalidRequestURL =>
      _h.fail("Expected a connection, got: " + err.message)
      _h.complete(false)
    end

  fun ref _http_client_connection(): http_client.HTTPClientConnection =>
    _http

  fun ref on_connected() =>
    _h.fail("Connected although the server never answered the handshake")
    _h.complete(false)

  fun ref on_connection_failure(reason: ConnectionFailureReason) =>
    match \exhaustive\ reason
    | ConnectionFailedTimeout =>
      _h.complete_action("timed out")
    | ConnectionFailedDNS =>
      _h.fail("Expected ConnectionFailedTimeout, got ConnectionFailedDNS")
      _h.complete(false)
    | ConnectionFailedTCP =>
      _h.fail("Expected ConnectionFailedTimeout, got ConnectionFailedTCP")
      _h.complete(false)
    | ConnectionFailedSSL =>
      _h.fail("Expected ConnectionFailedTimeout, got ConnectionFailedSSL")
      _h.complete(false)
    | ConnectionFailedTimerError =>
      _h.fail(
        "Expected ConnectionFailedTimeout, got ConnectionFailedTimerError")
      _h.complete(false)
    end

actor \nodoc\ _SilentServer
  is (TCPConnectionActor & ServerLifecycleEventReceiver)
  """
  Holds an accepted connection open and never sends a byte.
  """
  var _tcp_connection: TCPConnection = TCPConnection.none()

  new create(fd: U32, auth: TCPServerAuth) =>
    _tcp_connection = TCPConnection.server(auth, fd, this, this)

  fun ref _connection(): TCPConnection =>
    _tcp_connection

  fun ref _on_start_failure(reason: StartFailureReason) =>
    None
