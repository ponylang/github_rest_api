use "json"
use "net"
use "pony_test"
use req = "request"

primitive \nodoc\ _TestUnverifiedRequestResponder
  """
  Builds a mock responder for a test that expects the client to reject the mock
  server's untrusted certificate. If a request arrives anyway, the client sent
  it over unverified TLS, so the responder fails the test. It still returns
  `response` so that the client sees a normal reply.
  """
  fun apply(h: TestHelper, response: String): _Responder =>
    {(request: String)(h, response): String =>
      h.fail("server received a request: credentials sent over unverified TLS")
      response
    } val

actor \nodoc\ _TestSSLRejectedDeleteReceiver is req.DeleteResultReceiver
  let _h: TestHelper

  new create(h: TestHelper) =>
    _h = h

  be success() =>
    _h.fail("Expected an SSL handshake failure, got success")
    _h.complete(false)

  be failure(status: U16, response_body: String, message: String) =>
    _h.assert_eq[U16](0, status)
    _h.assert_eq[String]("", response_body)
    _h.assert_eq[String]("SSL handshake failed", message)
    _h.complete(true)

actor \nodoc\ _TestSSLRejectedCheckReceiver is req.CheckResultReceiver
  let _h: TestHelper

  new create(h: TestHelper) =>
    _h = h

  be success(value: Bool) =>
    _h.fail("Expected an SSL handshake failure, got success")
    _h.complete(false)

  be failure(status: U16, response_body: String, message: String) =>
    _h.assert_eq[U16](0, status)
    _h.assert_eq[String]("", response_body)
    _h.assert_eq[String]("SSL handshake failed", message)
    _h.complete(true)

actor \nodoc\ _TestSSLRejectedLinkedReceiver is req.LinkedResultReceiver
  let _h: TestHelper

  new create(h: TestHelper) =>
    _h = h

  be success(json: JSONNav, link_header: String) =>
    _h.fail("Expected an SSL handshake failure, got success")
    _h.complete(false)

  be failure(status: U16, response_body: String, message: String) =>
    _h.assert_eq[U16](0, status)
    _h.assert_eq[String]("", response_body)
    _h.assert_eq[String]("SSL handshake failed", message)
    _h.complete(true)

class \nodoc\ _TestDefaultSSLJSONRequesterRejectsUntrustedCert is UnitTest
  fun name(): String =>
    "request-actors/default-ssl/json-requester-rejects-untrusted-cert"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48125"
    let url = _TestURL(_TestHost(), port, "/tls")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root), _TestToken("test-token")?)
    let receiver = _TestJSONFailureReceiver(h, 0, "", "SSL handshake failed")
    let body = """{"greeting":"hello"}"""
    let responder =
      _TestUnverifiedRequestResponder(
        h,
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
          "\r\n" +
          body)
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestDefaultSSLNoContentRequesterRejectsUntrustedCert is UnitTest
  fun name(): String =>
    "request-actors/default-ssl/no-content-requester-rejects-untrusted-cert"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48126"
    let url = _TestURL(_TestHost(), port, "/tls")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root), _TestToken("test-token")?)
    let receiver = _TestSSLRejectedDeleteReceiver(h)
    let responder =
      _TestUnverifiedRequestResponder(h, "HTTP/1.1 204 No Content\r\n\r\n")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestDefaultSSLCheckRequesterRejectsUntrustedCert is UnitTest
  fun name(): String =>
    "request-actors/default-ssl/check-requester-rejects-untrusted-cert"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48127"
    let url = _TestURL(_TestHost(), port, "/tls")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root), _TestToken("test-token")?)
    let receiver = _TestSSLRejectedCheckReceiver(h)
    let responder =
      _TestUnverifiedRequestResponder(h, "HTTP/1.1 204 No Content\r\n\r\n")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestDefaultSSLLinkedJSONRequesterRejectsUntrustedCert is UnitTest
  fun name(): String =>
    "request-actors/default-ssl/linked-requester-rejects-untrusted-cert"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48128"
    let url = _TestURL(_TestHost(), port, "/tls")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root), _TestToken("test-token")?)
    let receiver = _TestSSLRejectedLinkedReceiver(h)
    let body = """{"greeting":"hello"}"""
    let responder =
      _TestUnverifiedRequestResponder(
        h,
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
          "\r\n" +
          body)
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

actor \nodoc\ _TestSSLRejectedMultiJSONReceiver
  is req.JSONRequesterResultReceiver
  let _h: TestHelper
  let _expected: USize
  var _failures: USize = 0

  new create(h: TestHelper, expected: USize) =>
    _h = h
    _expected = expected

  be success(json: JSONNav) =>
    _h.fail("Expected an SSL handshake failure, got success")
    _h.complete(false)

  be failure(status: U16, response_body: String, message: String) =>
    _h.assert_eq[U16](0, status)
    _h.assert_eq[String]("", response_body)
    _h.assert_eq[String]("SSL handshake failed", message)
    _failures = _failures + 1
    if _failures == _expected then
      _h.complete(true)
    end

class \nodoc\ _TestDefaultSSLSharedAcrossConcurrentRequests is UnitTest
  fun name(): String =>
    "request-actors/default-ssl/shared-across-concurrent-requests"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48142"
    let url = _TestURL(_TestHost(), port, "/tls")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root), _TestToken("test-token")?)
    let count: USize = 4
    let receiver = _TestSSLRejectedMultiJSONReceiver(h, count)
    let body = """{"greeting":"hello"}"""
    let responder =
      _TestUnverifiedRequestResponder(
        h,
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
          "\r\n" +
          body)
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver, count) =>
          var i: USize = 0
          while i < count do
            req.JSONRequester.get(creds, url, receiver)
            i = i + 1
          end
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestDefaultSSLVerifiesGitHub is UnitTest
  """
  Sends a request to the real api.github.com with the default SSL context.
  It fails if the default context can't verify api.github.com's certificate
  with the certificate authorities it loads. It needs network access.
  """
  fun name(): String =>
    "integration/default-ssl/verifies-api-github-com"

  fun ref apply(h: TestHelper) =>
    h.long_test(30_000_000_000)
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    req.JSONRequester.get(
      creds,
      "https://api.github.com/rate_limit",
      _TestDefaultSSLGitHubReceiver(h))

actor \nodoc\ _TestDefaultSSLGitHubReceiver is req.JSONRequesterResultReceiver
  let _h: TestHelper

  new create(h: TestHelper) =>
    _h = h

  be success(json: JSONNav) =>
    _h.complete(true)

  be failure(status: U16, response_body: String, message: String) =>
    _h.fail(
      "Request to api.github.com failed: status=" + status.string() +
        " message=" + message + " body=" + response_body)
    _h.complete(false)
