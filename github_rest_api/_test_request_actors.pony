use "json"
use "net"
use "pony_test"
use req = "request"

// --- Test receiver actors ---

actor \nodoc\ _TestJSONSuccessReceiver is req.JSONRequesterResultReceiver
  let _h: TestHelper
  let _expected_key: String
  let _expected_value: String

  new create(
    h: TestHelper,
    expected_key: String,
    expected_value: String)
  =>
    _h = h
    _expected_key = expected_key
    _expected_value = expected_value

  be success(json: JSONNav) =>
    try
      let actual = json(_expected_key).as_string()?
      _h.assert_eq[String](_expected_value, actual)
      _h.complete(true)
    else
      _h.fail("Failed to read expected key from JSON")
      _h.complete(false)
    end

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.fail(
      "Expected success, got failure: status=" +
        status.string() + " body=" + response_body +
        " msg=" + message)
    _h.complete(false)

actor \nodoc\ _TestJSONFailureReceiver is req.JSONRequesterResultReceiver
  let _h: TestHelper
  let _expected_status: U16
  let _expected_body: String
  let _expected_message: String

  new create(
    h: TestHelper,
    expected_status: U16,
    expected_body: String,
    expected_message: String)
  =>
    _h = h
    _expected_status = expected_status
    _expected_body = expected_body
    _expected_message = expected_message

  be success(json: JSONNav) =>
    _h.fail("Expected failure, got success")
    _h.complete(false)

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.assert_eq[U16](_expected_status, status)
    _h.assert_eq[String](_expected_body, response_body)
    _h.assert_eq[String](_expected_message, message)
    _h.complete(true)

actor \nodoc\ _TestDeleteSuccessReceiver is req.DeleteResultReceiver
  let _h: TestHelper

  new create(h: TestHelper) =>
    _h = h

  be success() =>
    _h.complete(true)

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.fail(
      "Expected success, got failure: status=" +
        status.string() + " body=" + response_body +
        " msg=" + message)
    _h.complete(false)

actor \nodoc\ _TestDeleteFailureReceiver is req.DeleteResultReceiver
  let _h: TestHelper
  let _expected_status: U16
  let _expected_body: String
  let _expected_message: String

  new create(
    h: TestHelper,
    expected_status: U16,
    expected_body: String,
    expected_message: String = "")
  =>
    _h = h
    _expected_status = expected_status
    _expected_body = expected_body
    _expected_message = expected_message

  be success() =>
    _h.fail("Expected failure, got success")
    _h.complete(false)

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.assert_eq[U16](_expected_status, status)
    _h.assert_eq[String](_expected_body, response_body)
    _h.assert_eq[String](_expected_message, message)
    _h.complete(true)

actor \nodoc\ _TestCheckSuccessReceiver is req.CheckResultReceiver
  let _h: TestHelper
  let _expected: Bool

  new create(h: TestHelper, expected: Bool) =>
    _h = h
    _expected = expected

  be success(value: Bool) =>
    _h.assert_eq[Bool](_expected, value)
    _h.complete(true)

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.fail(
      "Expected success(" + _expected.string() +
        "), got failure: status=" + status.string() +
        " body=" + response_body + " msg=" + message)
    _h.complete(false)

actor \nodoc\ _TestCheckFailureReceiver is req.CheckResultReceiver
  let _h: TestHelper
  let _expected_status: U16
  let _expected_body: String
  let _expected_message: String

  new create(
    h: TestHelper,
    expected_status: U16,
    expected_body: String,
    expected_message: String = "")
  =>
    _h = h
    _expected_status = expected_status
    _expected_body = expected_body
    _expected_message = expected_message

  be success(value: Bool) =>
    _h.fail(
      "Expected failure, got success(" +
        value.string() + ")")
    _h.complete(false)

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.assert_eq[U16](_expected_status, status)
    _h.assert_eq[String](_expected_body, response_body)
    _h.assert_eq[String](_expected_message, message)
    _h.complete(true)

actor \nodoc\ _TestLinkedSuccessReceiver is req.LinkedResultReceiver
  let _h: TestHelper
  let _expected_key: String
  let _expected_value: String
  let _expected_link: String

  new create(
    h: TestHelper,
    expected_key: String,
    expected_value: String,
    expected_link: String)
  =>
    _h = h
    _expected_key = expected_key
    _expected_value = expected_value
    _expected_link = expected_link

  be success(json: JSONNav, link_header: String) =>
    try
      let actual = json(_expected_key).as_string()?
      _h.assert_eq[String](_expected_value, actual)
      _h.assert_eq[String](_expected_link, link_header)
      _h.complete(true)
    else
      _h.fail("Failed to read expected key from JSON")
      _h.complete(false)
    end

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.fail(
      "Expected success, got failure: status=" +
        status.string() + " body=" + response_body +
        " msg=" + message)
    _h.complete(false)

actor \nodoc\ _TestLinkedFailureReceiver is req.LinkedResultReceiver
  let _h: TestHelper
  let _expected_status: U16
  let _expected_body: String
  let _expected_message: String

  new create(
    h: TestHelper,
    expected_status: U16,
    expected_body: String,
    expected_message: String = "")
  =>
    _h = h
    _expected_status = expected_status
    _expected_body = expected_body
    _expected_message = expected_message

  be success(json: JSONNav, link_header: String) =>
    _h.fail("Expected failure, got success")
    _h.complete(false)

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _h.assert_eq[U16](_expected_status, status)
    _h.assert_eq[String](_expected_body, response_body)
    _h.assert_eq[String](_expected_message, message)
    _h.complete(true)

// --- Test classes ---
class \nodoc\ _TestJSONRequesterGetSuccess is UnitTest
  fun name(): String => "request-actors/json-requester/get-success"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48100"
    let url = _TestURL(host, port, "/test")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONSuccessReceiver(h, "greeting", "hello")
    let responder: _Responder =
      {(request: String): String =>
        let body = """{"greeting":"hello"}"""
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterGetFailure is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-failure"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48101"
    let url = _TestURL(host, port, "/missing")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONFailureReceiver(
        h, 404, "not found here", "")
    let responder: _Responder =
      {(request: String): String =>
        let body = "not found here"
        "HTTP/1.1 404 Not Found\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostSuccess is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-success"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48102"
    let url = _TestURL(host, port, "/create")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONSuccessReceiver(h, "id", "42")
    let responder: _Responder =
      {(request: String): String =>
        let body = """{"id":"42"}"""
        "HTTP/1.1 201 Created\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.post(
            creds, url, "{}", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterGetRedirect is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48103"
    let url = _TestURL(host, port, "/original")
    let redirect_target =
      _TestURL(host, port, "/redirected")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONSuccessReceiver(
        h, "status", "redirected")
    let responder: _Responder =
      {(request: String)(redirect_target): String =>
        if request.contains("GET /redirected") then
          let body = """{"status":"redirected"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 301 Moved Permanently\r\n" +
            "Location: " + redirect_target + "\r\n" +
            "Content-Length: 0\r\n" +
            "\r\n"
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterGetParseError is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-parse-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48104"
    let url = _TestURL(host, port, "/bad-json")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONFailureReceiver(
        h, 200, "", "Failed to parse response")
    let responder: _Responder =
      {(request: String): String =>
        let body = "this is not json{{"
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentDeleteSuccess is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-success"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48105"
    let url = _TestURL(host, port, "/delete-me")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver = _TestDeleteSuccessReceiver(h)
    let responder: _Responder =
      {(request: String): String =>
        if request.at("DELETE /delete-me HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\n" +
            "Content-Length: 0\r\n" +
            "\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\n" +
            "Content-Length: 0\r\n" +
            "\r\n"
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
          req.NoContentRequester.delete(
            creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentDeleteFailure is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-failure"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48106"
    let url = _TestURL(host, port, "/no-access")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestDeleteFailureReceiver(h, 403, "forbidden")
    let responder: _Responder =
      {(request: String): String =>
        let body = "forbidden"
        "HTTP/1.1 403 Forbidden\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(
            creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequester204 is UnitTest
  fun name(): String =>
    "request-actors/check-requester/204-true"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48107"
    let url = _TestURL(host, port, "/starred")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestCheckSuccessReceiver(h, true)
    let responder: _Responder =
      {(request: String): String =>
        if request.at("GET /starred HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\n" +
            "Content-Length: 0\r\n" +
            "\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\n" +
            "Content-Length: 0\r\n" +
            "\r\n"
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequester404 is UnitTest
  fun name(): String =>
    "request-actors/check-requester/404-false"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48108"
    let url = _TestURL(host, port, "/not-starred")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestCheckSuccessReceiver(h, false)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 404 Not Found\r\n" +
          "Content-Length: 0\r\n" +
          "\r\n"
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterOther is UnitTest
  fun name(): String =>
    "request-actors/check-requester/other-failure"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48109"
    let url = _TestURL(host, port, "/broken")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestCheckFailureReceiver(h, 500, "server error")
    let responder: _Responder =
      {(request: String): String =>
        let body = "server error"
        "HTTP/1.1 500 Internal Server Error\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedWithLink is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/with-link-header"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48110"
    let url = _TestURL(host, port, "/list")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let link_value =
      "<https://api.github.com/repos?page=2>" +
        "; rel=\"next\""
    let receiver =
      _TestLinkedSuccessReceiver(
        h, "item", "one", link_value)
    let responder: _Responder =
      {(request: String)(link_value): String =>
        let body = """{"item":"one"}"""
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "Link: " + link_value + "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedNoLink is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/no-link-header"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48111"
    let url = _TestURL(host, port, "/list")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestLinkedSuccessReceiver(
        h, "item", "two", "")
    let responder: _Responder =
      {(request: String): String =>
        let body = """{"item":"two"}"""
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedFailure is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/failure"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48112"
    let url = _TestURL(host, port, "/broken")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestLinkedFailureReceiver(
        h, 500, "internal error")
    let responder: _Responder =
      {(request: String): String =>
        let body = "internal error"
        "HTTP/1.1 500 Internal Server Error\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestBearerTokenSent is UnitTest
  fun name(): String =>
    "request-actors/bearer-token-sent"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48113"
    let url = _TestURL(host, port, "/auth-check")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where
          token' = "ghp_test_token_12345",
          ssl_ctx' = sslctx)
    let receiver =
      _TestJSONSuccessReceiver(h, "result", "ok")
    let responder: _Responder =
      {(request: String): String =>
        let body =
          if request.contains(
            "authorization: Bearer " +
              "ghp_test_token_12345")
          then """{"result":"ok"}"""
          else """{"result":"missing-auth"}"""
          end
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoTokenNoAuthHeader is UnitTest
  fun name(): String =>
    "request-actors/no-token-no-auth-header"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48114"
    let url = _TestURL(host, port, "/no-auth-check")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONSuccessReceiver(h, "result", "ok")
    let responder: _Responder =
      {(request: String): String =>
        let body =
          if request.contains("authorization:")
          then """{"result":"unexpected-auth"}"""
          else """{"result":"ok"}"""
          end
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() +
          "\r\n" +
          "\r\n" +
          body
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestNoContentRequesterInvalidURL is UnitTest
  fun name(): String => "request-actors/no-content-requester/invalid-url"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestDeleteFailureReceiver(h, 0, "", "Unable to parse URL: /no-authority")
    req.NoContentRequester.delete(creds, "/no-authority", receiver)

class \nodoc\ iso _TestCheckRequesterInvalidURL is UnitTest
  fun name(): String => "request-actors/check-requester/invalid-url"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestCheckFailureReceiver(h, 0, "", "Unable to parse URL: /no-authority")
    req.CheckRequester(creds, "/no-authority", receiver)

class \nodoc\ iso _TestJSONRequesterRejectsControlCharsURL is UnitTest
  fun name(): String => "request-actors/json-requester/rejects-control-chars"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let url = _TestURL(_TestHost(), "1", "/a\r\nX-Injected: 1")
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestJSONFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    req.JSONRequester.get(creds, url, receiver)

class \nodoc\ iso _TestLinkedRequesterRejectsControlCharsURL is UnitTest
  fun name(): String => "request-actors/linked-requester/rejects-control-chars"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let url = _TestURL(_TestHost(), "1", "/a\r\nX-Injected: 1")
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestLinkedFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    req.LinkedJSONRequester(creds, url, receiver)

class \nodoc\ iso _TestNoContentRequesterRejectsControlCharsURL is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/rejects-control-chars"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let url = _TestURL(_TestHost(), "1", "/a\r\nX-Injected: 1")
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestDeleteFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    req.NoContentRequester.delete(creds, url, receiver)

class \nodoc\ iso _TestCheckRequesterRejectsControlCharsURL is UnitTest
  fun name(): String => "request-actors/check-requester/rejects-control-chars"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let url = _TestURL(_TestHost(), "1", "/a\r\nX-Injected: 1")
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestCheckFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    req.CheckRequester(creds, url, receiver)

class \nodoc\ iso _TestJSONRequesterRejectsHTTPURL is UnitTest
  """
  Runs a TLS listener on the URL's port, so the test fails if the requester
  connects for an `http` URL.
  """
  fun name(): String => "request-actors/json-requester/rejects-http-url"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let url: String val = "http://" + _TestHost() + ":48199/x"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let receiver =
      _TestJSONFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    let responder: _Responder =
      {(request: String): String =>
        h.fail("The requester connected for an http URL")
        ""
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48199",
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestLinkedRequesterRejectsHTTPURL is UnitTest
  fun name(): String => "request-actors/linked-requester/rejects-http-url"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let url: String val = "http://" + _TestHost() + ":1/x"
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestLinkedFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    req.LinkedJSONRequester(creds, url, receiver)

class \nodoc\ iso _TestNoContentRequesterRejectsHTTPURL is UnitTest
  fun name(): String => "request-actors/no-content-requester/rejects-http-url"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let url: String val = "http://" + _TestHost() + ":1/x"
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestDeleteFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    req.NoContentRequester.delete(creds, url, receiver)

class \nodoc\ iso _TestCheckRequesterRejectsHTTPURL is UnitTest
  fun name(): String => "request-actors/check-requester/rejects-http-url"

  fun ref apply(h: TestHelper) =>
    h.long_test(5_000_000_000)
    let url: String val = "http://" + _TestHost() + ":1/x"
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let receiver =
      _TestCheckFailureReceiver(h, 0, "", "Unable to parse URL: " + url)
    req.CheckRequester(creds, url, receiver)

// --- URL helper ---
primitive \nodoc\ _TestURL
  fun apply(
    host: String,
    port: String,
    path: String)
    : String val
  =>
    recover val
      "https://" + host + ":" + port + path
    end
