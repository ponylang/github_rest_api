use "net"
use "pony_test"
use req = "request"

primitive \nodoc\ _TestRateLimitedResponder
  """
  Answers every request with a primary rate limit response copied from
  GitHub: a 403 with `x-ratelimit-remaining: 0`, `x-ratelimit-reset`, and the
  "API rate limit exceeded" message.
  """
  fun body(): String =>
    """{"message":"API rate limit exceeded for 192.0.2.1."}"""

  fun expected(): req.RequestError =>
    req.RateLimited(403, body(), 1796447543)

  fun apply(): _Responder =>
    let b = body()
    {(request: String)(b): String =>
      "HTTP/1.1 403 Forbidden\r\n" +
        "x-ratelimit-remaining: 0\r\n" +
        "x-ratelimit-reset: 1796447543\r\n" +
        "Content-Length: " + b.size().string() + "\r\n" +
        "\r\n" +
        b
    } val

class \nodoc\ _TestJSONRequesterRateLimited is UnitTest
  fun name(): String => "request-actors/json-requester/rate-limited"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let url = _TestURL(_TestHost(), "48242", "/limited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONFailureReceiver(h, _TestRateLimitedResponder.expected())
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48242",
        sslctx,
        _TestRateLimitedResponder(),
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedRequesterRateLimited is UnitTest
  fun name(): String => "request-actors/linked-requester/rate-limited"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let url = _TestURL(_TestHost(), "48243", "/limited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestLinkedFailureReceiver(h, _TestRateLimitedResponder.expected())
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48243",
        sslctx,
        _TestRateLimitedResponder(),
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequesterRateLimited is UnitTest
  fun name(): String => "request-actors/no-content-requester/rate-limited"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let url = _TestURL(_TestHost(), "48244", "/limited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestDeleteFailureReceiver(h, _TestRateLimitedResponder.expected())
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48244",
        sslctx,
        _TestRateLimitedResponder(),
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterRateLimited is UnitTest
  fun name(): String => "request-actors/check-requester/rate-limited"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let url = _TestURL(_TestHost(), "48245", "/limited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestCheckFailureReceiver(h, _TestRateLimitedResponder.expected())
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48245",
        sslctx,
        _TestRateLimitedResponder(),
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)
