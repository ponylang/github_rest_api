use "net"
use "pony_test"
use "time"
use req = "request"

actor \nodoc\ _TestOneCheckSuccessReceiver
  is (req.CheckResultReceiver & _TestGraceTarget)
  """
  Fails the test unless it gets exactly one callback: a success with the
  expected boolean value. Completes the test 300 ms after the first callback,
  so a second callback in that window fails the test.
  """
  let _h: TestHelper
  let _expected: Bool
  let _timers: Timers = Timers
  var _calls: USize = 0

  new create(h: TestHelper, expected: Bool) =>
    _h = h
    _expected = expected
    h.dispose_when_done(_timers)

  be success(value: Bool) =>
    _h.assert_eq[Bool](_expected, value)
    _count()

  be failure(err: req.RequestError) =>
    _h.fail("Expected success, got failure: " + err.message())
    _count()

  fun ref _count() =>
    _calls = _calls + 1
    if _calls == 1 then
      _timers(Timer(_TestGraceNotify(this), 300_000_000))
    end

  be _grace_over() =>
    _h.assert_eq[USize](1, _calls)
    _h.complete(_calls == 1)

actor \nodoc\ _TestOneCheckFailureReceiver
  is (req.CheckResultReceiver & _TestGraceTarget)
  """
  Fails the test unless it gets exactly one callback: a failure equal to
  `expected`. It completes the test 300 ms after the first callback, so a
  second callback in that window fails the test.
  """
  let _h: TestHelper
  let _expected: req.RequestError
  let _timers: Timers = Timers
  var _calls: USize = 0

  new create(h: TestHelper, expected: req.RequestError) =>
    _h = h
    _expected = expected
    h.dispose_when_done(_timers)

  be success(value: Bool) =>
    _h.fail("Expected a failure, got success: " + value.string())
    _count()

  be failure(err: req.RequestError) =>
    _TestAssertRequestError(_h, _expected, err)
    _count()

  fun ref _count() =>
    _calls = _calls + 1
    if _calls == 1 then
      _timers(Timer(_TestGraceNotify(this), 300_000_000))
    end

  be _grace_over() =>
    _h.assert_eq[USize](1, _calls)
    _h.complete(_calls == 1)

class \nodoc\ _TestJSONRequesterPrematureCloseBeforeStatus is UnitTest
  fun name(): String =>
    "request-actors/json-requester/premature-close-before-status"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48175"
    let url = _TestURL(_TestHost(), port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder = {(request: String): String => "" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedRequesterPrematureCloseBeforeStatus is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/premature-close-before-status"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48176"
    let url = _TestURL(_TestHost(), port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder = {(request: String): String => "" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequesterPrematureCloseBeforeStatus is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/premature-close-before-status"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48177"
    let url = _TestURL(_TestHost(), port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder = {(request: String): String => "" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterPrematureCloseBeforeStatus is UnitTest
  fun name(): String =>
    "request-actors/check-requester/premature-close-before-status"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48178"
    let url = _TestURL(_TestHost(), port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder = {(request: String): String => "" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPrematureCloseMidHeaders is UnitTest
  fun name(): String =>
    "request-actors/json-requester/premature-close-mid-headers"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48179"
    let url = _TestURL(_TestHost(), port, "/mid-headers")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\nContent-Type: application/json"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPrematureCloseTruncatedBody is UnitTest
  fun name(): String =>
    "request-actors/json-requester/premature-close-truncated-body"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48180"
    let url = _TestURL(_TestHost(), port, "/truncated")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\n{\"a\":"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPrematureCloseIncompleteChunked is UnitTest
  fun name(): String =>
    "request-actors/json-requester/premature-close-incomplete-chunked"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48181"
    let url = _TestURL(_TestHost(), port, "/chunked")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhel"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedRequesterPrematureCloseTruncatedBody is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/premature-close-truncated-body"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48182"
    let url = _TestURL(_TestHost(), port, "/truncated")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\n{\"a\":"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequesterPrematureCloseTruncatedBody is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/premature-close-truncated-body"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48183"
    let url = _TestURL(_TestHost(), port, "/truncated")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 500 Internal Server Error\r\nContent-Length: 100\r\n\r\nerr"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterPrematureCloseTruncatedBody is UnitTest
  fun name(): String =>
    "request-actors/check-requester/premature-close-truncated-body"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48184"
    let url = _TestURL(_TestHost(), port, "/truncated")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 500 Internal Server Error\r\nContent-Length: 100\r\n\r\nerr"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterRedirectThenPrematureClose is UnitTest
  fun name(): String =>
    "request-actors/json-requester/redirect-then-premature-close"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48185"
    let url = _TestURL(host, port, "/start")
    let target = _TestURL(host, port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String)(target): String =>
        if request.at("GET /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", target)
        elseif request.at("GET /closed HTTP/1.1\r\n", 0) then
          ""
        else
          "HTTP/1.1 500 Unexpected\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedRequesterRedirectThenPrematureClose is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-then-premature-close"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48196"
    let url = _TestURL(host, port, "/start")
    let target = _TestURL(host, port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String)(target): String =>
        if request.at("GET /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", target)
        elseif request.at("GET /closed HTTP/1.1\r\n", 0) then
          ""
        else
          "HTTP/1.1 500 Unexpected\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequesterRedirectThenPrematureClose is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/redirect-then-premature-close"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48197"
    let url = _TestURL(host, port, "/start")
    let target = _TestURL(host, port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String)(target): String =>
        if request.at("DELETE /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", target)
        elseif request.at("DELETE /closed HTTP/1.1\r\n", 0) then
          ""
        else
          "HTTP/1.1 500 Unexpected\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterRedirectThenPrematureClose is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-then-premature-close"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48432"
    let url = _TestURL(host, port, "/start")
    let target = _TestURL(host, port, "/closed")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckFailureReceiver(h, req.ConnectionClosedEarly)
    let responder: _Responder =
      {(request: String)(target): String =>
        if request.at("GET /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", target)
        elseif request.at("GET /closed HTTP/1.1\r\n", 0) then
          ""
        else
          "HTTP/1.1 500 Unexpected\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterCloseDelimitedSuccess is UnitTest
  fun name(): String => "request-actors/json-requester/close-delimited-success"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48186"
    let url = _TestURL(_TestHost(), port, "/close-delimited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "greeting", "hello")
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\n\r\n{\"greeting\":\"hello\"}"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedRequesterCloseDelimitedSuccess is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/close-delimited-success"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48187"
    let url = _TestURL(_TestHost(), port, "/close-delimited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedSuccessReceiver(h, "greeting", "hello", "")
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\n\r\n{\"greeting\":\"hello\"}"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequesterCloseDelimitedFailure is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/close-delimited-failure"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48188"
    let url = _TestURL(_TestHost(), port, "/close-delimited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(h, req.UnexpectedStatus(403, "forbidden"))
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 403 Forbidden\r\n\r\nforbidden"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequester204CloseSingleDelivery is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/204-close-single-delivery"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48189"
    let url = _TestURL(_TestHost(), port, "/no-content")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteSuccessReceiver(h)
    let responder: _Responder =
      {(request: String): String => "HTTP/1.1 204 No Content\r\n\r\n" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterCloseDelimited404 is UnitTest
  fun name(): String => "request-actors/check-requester/close-delimited-404"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48190"
    let url = _TestURL(_TestHost(), port, "/close-delimited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckSuccessReceiver(h, false)
    let responder: _Responder =
      {(request: String): String => "HTTP/1.1 404 Not Found\r\n\r\n" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequester204CloseSingleDelivery is UnitTest
  fun name(): String =>
    "request-actors/check-requester/204-close-single-delivery"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48195"
    let url = _TestURL(_TestHost(), port, "/no-content")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckSuccessReceiver(h, true)
    let responder: _Responder =
      {(request: String): String => "HTTP/1.1 204 No Content\r\n\r\n" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterCloseDelimited500 is UnitTest
  fun name(): String => "request-actors/check-requester/close-delimited-500"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48198"
    let url = _TestURL(_TestHost(), port, "/close-delimited")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneCheckFailureReceiver(h, req.UnexpectedStatus(500, "server error"))
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 500 Internal Server Error\r\n\r\nserver error"
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterParseErrorSingleDelivery is UnitTest
  fun name(): String =>
    "request-actors/json-requester/parse-error-single-delivery"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48191"
    let url = _TestURL(_TestHost(), port, "/bad-http")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONFailureReceiver(h, req.InvalidHTTPResponse)
    let responder: _Responder =
      {(request: String): String => "NOT HTTP\r\n\r\n" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedRequesterParseErrorSingleDelivery is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/parse-error-single-delivery"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48192"
    let url = _TestURL(_TestHost(), port, "/bad-http")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedFailureReceiver(h, req.InvalidHTTPResponse)
    let responder: _Responder =
      {(request: String): String => "NOT HTTP\r\n\r\n" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequesterParseErrorSingleDelivery is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/parse-error-single-delivery"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48193"
    let url = _TestURL(_TestHost(), port, "/bad-http")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteFailureReceiver(h, req.InvalidHTTPResponse)
    let responder: _Responder =
      {(request: String): String => "NOT HTTP\r\n\r\n" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterParseErrorSingleDelivery is UnitTest
  fun name(): String =>
    "request-actors/check-requester/parse-error-single-delivery"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48194"
    let url = _TestURL(_TestHost(), port, "/bad-http")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckFailureReceiver(h, req.InvalidHTTPResponse)
    let responder: _Responder =
      {(request: String): String => "NOT HTTP\r\n\r\n" } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val
        where close_after_response = true)
    h.dispose_when_done(listener)
