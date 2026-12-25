use "json"
use "net"
use "pony_test"
use "time"
use req = "request"

actor \nodoc\ _TestOneJSONFailureReceiver
  is (req.JSONRequesterResultReceiver & _TestGraceTarget)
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

  be success(json: JSONNav, creds: req.Credentials) =>
    _h.fail("Expected a failure, got success")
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

actor \nodoc\ _TestOneLinkedFailureReceiver
  is (req.LinkedResultReceiver & _TestGraceTarget)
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

  be success(json: JSONNav, link_header: String, creds: req.Credentials) =>
    _h.fail("Expected a failure, got success")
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

primitive \nodoc\ _TestRedirectResponse
  """
  A redirect with an empty body. With no body, the connection calls
  `on_response_complete` right after `on_response`, so a requester that keeps
  going after it refuses the redirect sends the receiver a second callback.
  """
  fun apply(status: String, location: String): String =>
    "HTTP/1.1 " + status + "\r\n" +
      "Location: " + location + "\r\n" +
      "Content-Length: 0\r\n" +
      "\r\n"

primitive \nodoc\ _TestOtherOriginResponder
  """
  The responder for a server that a refused redirect points at. Any request it
  receives means the requester followed the redirect, so it fails the test.
  """
  fun apply(h: TestHelper): _Responder =>
    {(request: String)(h): String =>
      h.fail("A request reached the other origin: " + request)
      let body = """{"status":"followed"}"""
      "HTTP/1.1 200 OK\r\n" +
        "Content-Length: " + body.size().string() + "\r\n" +
        "\r\n" +
        body
    } val

class \nodoc\ _TestJSONRequesterRefusesCrossOriginRedirect is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-cross-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48129", "/start")
    let location = _TestURL(host, "48130", "/x")
    let target: String val = "https://" + host + ":48130"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_secret")?, ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h,
        req.RedirectRefused(
          307, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestRedirectResponse("307 Temporary Redirect", location)
      } val
    h.long_test(5_000_000_000)
    let other =
      _MockHTTPListener(
        h,
        "48130",
        sslctx,
        _TestOtherOriginResponder(h),
        {()(h, sslctx, responder, creds, url, receiver) =>
          let first =
            _MockHTTPListener(
              h,
              "48129",
              sslctx,
              responder,
              {()(creds, url, receiver) =>
                req.JSONRequester.get(creds, url, receiver)
              } val)
          h.dispose_when_done(first)
        } val)
    h.dispose_when_done(other)

class \nodoc\ _TestLinkedJSONRequesterRefusesCrossOriginRedirect is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-cross-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48131", "/start")
    let location = _TestURL(host, "48132", "/x")
    let target: String val = "https://" + host + ":48132"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_secret")?, ssl_ctx' = sslctx)
    let receiver =
      _TestOneLinkedFailureReceiver(
        h,
        req.RedirectRefused(
          301, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestRedirectResponse("301 Moved Permanently", location)
      } val
    h.long_test(5_000_000_000)
    let other =
      _MockHTTPListener(
        h,
        "48132",
        sslctx,
        _TestOtherOriginResponder(h),
        {()(h, sslctx, responder, creds, url, receiver) =>
          let first =
            _MockHTTPListener(
              h,
              "48131",
              sslctx,
              responder,
              {()(creds, url, receiver) =>
                req.LinkedJSONRequester(creds, url, receiver)
              } val)
          h.dispose_when_done(first)
        } val)
    h.dispose_when_done(other)

class \nodoc\ _TestLinkedJSONRequesterFollowsSameOriginRedirect is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-same-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48133"
    let url = _TestURL(host, port, "/original")
    let location = _TestURL(host, port, "/redirected")
    let link: String val =
      "<" + _TestURL(host, port, "/redirected?page=2") + ">; rel=\"next\""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestLinkedSuccessReceiver(h, "status", "redirected", link)
    let responder: _Responder =
      {(request: String)(location, link): String =>
        if request.contains("GET /redirected") then
          let body = """{"status":"redirected"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "Link: " + link + "\r\n" +
            "\r\n" +
            body
        else
          _TestRedirectResponse("301 Moved Permanently", location)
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterRefusesCrossSchemeRedirect is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-cross-scheme"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48134"
    let url = _TestURL(host, port, "/original")
    let location: String val = "http://" + host + ":" + port + "/x"
    let target: String val = "http://" + host + ":" + port
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h,
        req.RedirectRefused(
          307, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(h, location): String =>
        if request.contains("GET /x") then
          h.fail("The requester followed a redirect to a different scheme")
          let body = """{"status":"followed"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          _TestRedirectResponse("307 Temporary Redirect", location)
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

class \nodoc\ _TestJSONRequesterRelativeRedirect is UnitTest
  """
  `JSONRequester` resolves a path-relative `Location` against the request URL
  and follows it on the same origin.
  """
  fun name(): String =>
    "request-actors/json-requester/get-redirect-relative-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48135"
    let url = _TestURL(_TestHost(), port, "/dir/original")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "status", "resolved")
    let responder: _Responder =
      {(request: String): String =>
        if request.at("GET /dir/elsewhere HTTP/1.1\r\n", 0) then
          let body = """{"status":"resolved"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        elseif request.at("GET /dir/original HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", "elsewhere")
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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

class \nodoc\ _TestLinkedJSONRequesterRelativeRedirect is UnitTest
  """
  `LinkedJSONRequester` resolves a path-relative `Location` against the request
  URL and follows it on the same origin, returning both JSON and `Link`.
  """
  fun name(): String =>
    "request-actors/linked-requester/redirect-relative-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48136"
    let url = _TestURL(host, port, "/dir/original")
    let link: String val =
      "<" + _TestURL(host, port, "/dir/elsewhere?page=2") + ">; rel=\"next\""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneLinkedSuccessReceiver(h, "status", "resolved", link)
    let responder: _Responder =
      {(request: String)(link): String =>
        if request.at("GET /dir/elsewhere HTTP/1.1\r\n", 0) then
          let body = """{"status":"resolved"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "Link: " + link + "\r\n" +
            "\r\n" +
            body
        elseif request.at("GET /dir/original HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("301 Moved Permanently", "elsewhere")
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TestOversizedRedirectResponse
  """
  A redirect that declares a body larger than the connection accepts. The
  connection reports a parse error for it after `on_response`, so a requester
  that keeps going after it refuses the redirect sends the receiver a second
  callback.
  """
  fun apply(status: String, location: String): String =>
    "HTTP/1.1 " + status + "\r\n" +
      "Location: " + location + "\r\n" +
      "Content-Length: 99999999\r\n" +
      "\r\n"

class \nodoc\ _TestJSONRequesterRefusedRedirectIgnoresParseError is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-cross-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48137", "/start")
    let location = _TestURL(host, "48139", "/x")
    let target: String val = "https://" + host + ":48139"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h,
        req.RedirectRefused(
          307, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestOversizedRedirectResponse("307 Temporary Redirect", location)
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48137",
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedJSONRequesterRefusedRedirectIgnoresParseError
  is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-cross-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48138", "/start")
    let location = _TestURL(host, "48139", "/x")
    let target: String val = "https://" + host + ":48139"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneLinkedFailureReceiver(
        h,
        req.RedirectRefused(
          301, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestOversizedRedirectResponse("301 Moved Permanently", location)
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48138",
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

actor \nodoc\ _TestOneJSONSuccessReceiver
  is (req.JSONRequesterResultReceiver & _TestGraceTarget)
  """
  Fails the test unless it gets exactly one callback: a success whose JSON has
  `key` set to `value`. It completes the test 300 ms after the first callback,
  so a second callback in that window fails the test.
  """
  let _h: TestHelper
  let _key: String
  let _value: String
  let _timers: Timers = Timers
  var _calls: USize = 0

  new create(h: TestHelper, key: String, value: String) =>
    _h = h
    _key = key
    _value = value
    h.dispose_when_done(_timers)

  be success(json: JSONNav, creds: req.Credentials) =>
    try
      _h.assert_eq[String](_value, json(_key).as_string()?)
    else
      _h.fail("The JSON has no string at " + _key)
    end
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

actor \nodoc\ _TestOneLinkedSuccessReceiver
  is (req.LinkedResultReceiver & _TestGraceTarget)
  """
  Fails the test unless it gets exactly one callback: a success whose JSON has
  `key` set to `value` and whose `Link` header equals `expected_link`. It
  completes the test 300 ms after the first callback, so a second callback in
  that window fails the test.
  """
  let _h: TestHelper
  let _key: String
  let _value: String
  let _expected_link: String
  let _timers: Timers = Timers
  var _calls: USize = 0

  new create(
    h: TestHelper,
    key: String,
    value: String,
    expected_link: String = "")
  =>
    _h = h
    _key = key
    _value = value
    _expected_link = expected_link
    h.dispose_when_done(_timers)

  be success(json: JSONNav, link_header: String, creds: req.Credentials) =>
    try
      _h.assert_eq[String](_value, json(_key).as_string()?)
    else
      _h.fail("The JSON has no string at " + _key)
    end
    _h.assert_eq[String](_expected_link, link_header)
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

primitive \nodoc\ _TestFollowedOversizedResponder
  """
  A server that answers `/start` with an oversized same-origin redirect to
  `/x`, and `/x` with a 200 JSON body.
  """
  fun apply(status: String, location: String): _Responder =>
    {(request: String)(status, location): String =>
      if request.contains("GET /x") then
        let body = """{"status":"followed"}"""
        "HTTP/1.1 200 OK\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
          "\r\n" +
          body
      else
        _TestOversizedRedirectResponse(status, location)
      end
    } val

class \nodoc\ _TestJSONRequesterFollowedRedirectIgnoresParseError is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-same-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48140"
    let url = _TestURL(host, port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "status", "followed")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        _TestFollowedOversizedResponder(
          "307 Temporary Redirect", _TestURL(host, port, "/x")),
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedJSONRequesterFollowedRedirectIgnoresParseError
  is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-same-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48141"
    let url = _TestURL(host, port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedSuccessReceiver(h, "status", "followed")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        _TestFollowedOversizedResponder(
          "301 Moved Permanently", _TestURL(host, port, "/x")),
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TestHopChainResponder
  """
  Returns redirects to the next hop for `method` requests to `/hop/0` through
  `/hop/<hops - 1>`. For `method` requests to `/hop/<hops>`, returns
  `final_status` and `final_body` (with an optional `Link` header) when
  `succeed_at_limit` is true, or redirects to `/hop/<hops + 1>` when false.
  Fails the test on any other request.
  """
  fun apply(
    h: TestHelper,
    status: String,
    hops: USize,
    succeed_at_limit: Bool,
    link: String = "",
    method: String = "GET",
    final_status: String = "200 OK",
    final_body: String = """{"status":"done"}""")
    : _Responder
  =>
    {(request: String)
      (h, status, hops, succeed_at_limit, link, method, final_status,
        final_body)
      : String
    =>
      var i: USize = 0
      while i < hops do
        let expected: String val =
          method + " /hop/" + i.string() + " HTTP/1.1\r\n"
        if request.at(expected, 0) then
          return _TestRedirectResponse(status, "/hop/" + (i + 1).string())
        end
        i = i + 1
      end
      let limit_req: String val =
        method + " /hop/" + hops.string() + " HTTP/1.1\r\n"
      if request.at(limit_req, 0) then
        if succeed_at_limit then
          let link_line =
            if link.size() > 0 then "Link: " + link + "\r\n" else "" end
          return "HTTP/1.1 " + final_status + "\r\n" +
            "Content-Length: " + final_body.size().string() + "\r\n" +
            link_line +
            "\r\n" +
            final_body
        else
          return _TestRedirectResponse(status, "/hop/" + (hops + 1).string())
        end
      end
      h.fail("Unexpected request beyond hop limit: " + request)
      "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\n{}"
    } val

class \nodoc\ _TestJSONRequesterFollowsMaxRedirects is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-max-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48143"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "status", "done")
    let responder =
      _TestHopChainResponder(h, "307 Temporary Redirect", 5, true)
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

class \nodoc\ _TestLinkedJSONRequesterFollowsMaxRedirects is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-max-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48144"
    let url = _TestURL(host, port, "/hop/0")
    let link: String val =
      "<" + _TestURL(host, port, "/hop/5?page=2") + ">; rel=\"next\""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedSuccessReceiver(h, "status", "done", link)
    let responder =
      _TestHopChainResponder(h, "307 Temporary Redirect", 5, true, link)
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

class \nodoc\ _TestJSONRequesterRefusesTooManyRedirects is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-too-many-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48145"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h, req.RedirectRefused(307, "Too many redirects"))
    let responder =
      _TestHopChainResponder(h, "307 Temporary Redirect", 5, false)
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

class \nodoc\ _TestLinkedJSONRequesterRefusesTooManyRedirects is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-too-many-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48146"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneLinkedFailureReceiver(
        h, req.RedirectRefused(307, "Too many redirects"))
    let responder =
      _TestHopChainResponder(h, "307 Temporary Redirect", 5, false)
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

class \nodoc\ _TestJSONRequesterInvalidRedirectLocation is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-invalid-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48147"
    let url = _TestURL(_TestHost(), port, "/start")
    let bad_loc = "https://evil.example:99999/y"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h,
        req.RedirectRefused(307, "Invalid redirect Location: " + bad_loc))
    let responder: _Responder =
      {(request: String)(bad_loc): String =>
        _TestRedirectResponse("307 Temporary Redirect", bad_loc)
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

class \nodoc\ _TestLinkedJSONRequesterInvalidRedirectLocation is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-invalid-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48148"
    let url = _TestURL(_TestHost(), port, "/start")
    let bad_loc = "https://evil.example:99999/y"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneLinkedFailureReceiver(
        h,
        req.RedirectRefused(301, "Invalid redirect Location: " + bad_loc))
    let responder: _Responder =
      {(request: String)(bad_loc): String =>
        _TestRedirectResponse("301 Moved Permanently", bad_loc)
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

actor \nodoc\ _TestOneDeleteSuccessReceiver
  is (req.DeleteResultReceiver & _TestGraceTarget)
  """
  Fails the test unless it gets exactly one callback: a success. It completes
  the test 300 ms after the first callback, so a second callback in that window
  fails the test.
  """
  let _h: TestHelper
  let _timers: Timers = Timers
  var _calls: USize = 0

  new create(h: TestHelper) =>
    _h = h
    h.dispose_when_done(_timers)

  be success() =>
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

actor \nodoc\ _TestOneDeleteFailureReceiver
  is (req.DeleteResultReceiver & _TestGraceTarget)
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

  be success() =>
    _h.fail("Expected a failure, got success")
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

primitive \nodoc\ _TestRequestBody
  """
  Returns the body of a buffered HTTP request after `\r\n\r\n`.
  """
  fun apply(request: String): String =>
    try
      let sep = request.find("\r\n\r\n")?
      request.substring(sep + 4)
    else
      ""
    end

primitive \nodoc\ _TestNonFollowedResponder
  """
  Returns a `status` redirect to `/followed` with a non-empty body, and fails
  the test if a request targets `/followed`.
  """
  fun apply(h: TestHelper, status: String): _Responder =>
    {(request: String)(h, status): String =>
      if request.contains(" /followed ") then
        h.fail("Requester unexpectedly followed " + status + ": " + request)
        "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\n{}"
      else
        let body = """{"message":"Moved"}"""
        "HTTP/1.1 " + status + "\r\n" +
          "Location: /followed\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
          "\r\n" +
          body
      end
    } val

class \nodoc\ _TestJSONRequesterGetFollows302And308 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/get-redirect-302-and-308"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48149"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "status", "ok")
    let responder: _Responder =
      {(request: String): String =>
        if request.at("GET /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("302 Found", "/mid")
        elseif request.at("GET /mid HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("308 Permanent Redirect", "/done")
        elseif request.at("GET /done HTTP/1.1\r\n", 0) then
          let body = """{"status":"ok"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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

class \nodoc\ _TestLinkedJSONRequesterFollows302And308 is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/redirect-302-and-308"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48150"
    let url = _TestURL(host, port, "/start")
    let link: String val =
      "<" + _TestURL(host, port, "/done?page=2") + ">; rel=\"next\""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneLinkedSuccessReceiver(h, "status", "ok", link)
    let responder: _Responder =
      {(request: String)(link): String =>
        if request.at("GET /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("302 Found", "/mid")
        elseif request.at("GET /mid HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("308 Permanent Redirect", "/done")
        elseif request.at("GET /done HTTP/1.1\r\n", 0) then
          let body = """{"status":"ok"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "Link: " + link + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostFollows307And308 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-redirect-307-and-308"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48151"
    let url = _TestURL(_TestHost(), port, "/dir/start")
    let req_body = """{"name":"bug"}"""
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_secret")?, ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "created", "yes")
    let responder: _Responder =
      {(request: String)(h, req_body): String =>
        if not request.lower().contains(
          "authorization: bearer ghp_secret\r\n")
        then
          h.fail("Expected bearer token on POST hop: " + request)
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        if _TestRequestBody(request) != req_body then
          h.fail("Expected POST body " + req_body + ", got: " +
            _TestRequestBody(request))
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("POST /dir/start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", "mid")
        elseif request.at("POST /dir/mid HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("308 Permanent Redirect", "/done")
        elseif request.at("POST /done HTTP/1.1\r\n", 0) then
          let body = """{"created":"yes"}"""
          "HTTP/1.1 201 Created\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, req_body, receiver) =>
          req.JSONRequester.post(creds, url, req_body, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostDoesNotFollow301 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-no-redirect-301"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48152"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h, req.UnexpectedStatus(301, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "301 Moved Permanently")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.post(creds, url, """{"a":1}""", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostDoesNotFollow302 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-no-redirect-302"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48153"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h, req.UnexpectedStatus(302, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "302 Found")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.post(creds, url, """{"a":1}""", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostDoesNotFollow303 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-no-redirect-303"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48154"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h, req.UnexpectedStatus(303, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "303 See Other")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.post(creds, url, """{"a":1}""", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostRefusesCrossOrigin307 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-redirect-cross-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48155", "/start")
    let location = _TestURL(host, "48156", "/x")
    let target: String val = "https://" + host + ":48156"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_secret")?, ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h,
        req.RedirectRefused(
          307, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestRedirectResponse("307 Temporary Redirect", location)
      } val
    h.long_test(5_000_000_000)
    let other =
      _MockHTTPListener(
        h,
        "48156",
        sslctx,
        _TestOtherOriginResponder(h),
        {()(h, sslctx, responder, creds, url, receiver) =>
          let first =
            _MockHTTPListener(
              h,
              "48155",
              sslctx,
              responder,
              {()(creds, url, receiver) =>
                req.JSONRequester.post(creds, url, """{"a":1}""", receiver)
              } val)
          h.dispose_when_done(first)
        } val)
    h.dispose_when_done(other)

class \nodoc\ _TestJSONRequesterPostRefusesTooMany307 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-redirect-too-many-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48157"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h, req.RedirectRefused(307, "Too many redirects"))
    let responder =
      _TestHopChainResponder(
        h, "307 Temporary Redirect", 5, false where method = "POST")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.post(creds, url, """{"a":1}""", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPatchFollows307 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/patch-redirect-307"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48158"
    let url = _TestURL(_TestHost(), port, "/start")
    let req_body = """{"title":"updated"}"""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "status", "patched")
    let responder: _Responder =
      {(request: String)(h, req_body): String =>
        if _TestRequestBody(request) != req_body then
          h.fail("Expected PATCH body " + req_body + ", got: " +
            _TestRequestBody(request))
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("PATCH /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", "/done")
        elseif request.at("PATCH /done HTTP/1.1\r\n", 0) then
          let body = """{"status":"patched"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, req_body, receiver) =>
          req.JSONRequester.patch(creds, url, req_body, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPatchDoesNotFollow302 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/patch-no-redirect-302"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48159"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(
        h, req.UnexpectedStatus(302, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "302 Found")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.patch(creds, url, """{"a":1}""", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentDeleteFollows307And308 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-redirect-307-and-308"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48160"
    let url = _TestURL(_TestHost(), port, "/dir/old")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_secret")?, ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteSuccessReceiver(h)
    let responder: _Responder =
      {(request: String)(h): String =>
        if not request.lower().contains(
          "authorization: bearer ghp_secret\r\n")
        then
          h.fail("Expected bearer token on DELETE hop: " + request)
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("DELETE /dir/old HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", "mid")
        elseif request.at("DELETE /dir/mid HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("308 Permanent Redirect", "/done")
        elseif request.at("DELETE /done HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\n\r\n"
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentDeleteFollowsMaxRedirects is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-redirect-max-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48161"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteSuccessReceiver(h)
    let responder =
      _TestHopChainResponder(
        h,
        "307 Temporary Redirect",
        5,
        true
        where method = "DELETE",
        final_status = "204 No Content",
        final_body = "")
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

class \nodoc\ _TestNoContentDeleteRefusesTooManyRedirects is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-redirect-too-many-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48162"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(
        h, req.RedirectRefused(307, "Too many redirects"))
    let responder =
      _TestHopChainResponder(
        h, "307 Temporary Redirect", 5, false where method = "DELETE")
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

class \nodoc\ _TestNoContentDeleteRefusesCrossOrigin307 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-redirect-cross-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48163", "/start")
    let location = _TestURL(host, "48164", "/x")
    let target: String val = "https://" + host + ":48164"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_secret")?, ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(
        h,
        req.RedirectRefused(
          307, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestRedirectResponse("307 Temporary Redirect", location)
      } val
    h.long_test(5_000_000_000)
    let other =
      _MockHTTPListener(
        h,
        "48164",
        sslctx,
        _TestOtherOriginResponder(h),
        {()(h, sslctx, responder, creds, url, receiver) =>
          let first =
            _MockHTTPListener(
              h,
              "48163",
              sslctx,
              responder,
              {()(creds, url, receiver) =>
                req.NoContentRequester.delete(creds, url, receiver)
              } val)
          h.dispose_when_done(first)
        } val)
    h.dispose_when_done(other)

class \nodoc\ _TestNoContentDeleteRefusedRedirectIgnoresParseError is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-redirect-cross-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48165", "/start")
    let location = _TestURL(host, "48139", "/x")
    let target: String val = "https://" + host + ":48139"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(
        h,
        req.RedirectRefused(
          307, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestOversizedRedirectResponse("307 Temporary Redirect", location)
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48165",
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.delete(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentDeleteFollowedRedirectIgnoresParseError is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-redirect-same-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48166"
    let url = _TestURL(host, port, "/start")
    let location = _TestURL(host, port, "/x")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteSuccessReceiver(h)
    let responder: _Responder =
      {(request: String)(location): String =>
        if request.at("DELETE /x HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\n\r\n"
        else
          _TestOversizedRedirectResponse("307 Temporary Redirect", location)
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
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentDeleteDoesNotFollow301 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-no-redirect-301"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48167"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(
        h, req.UnexpectedStatus(301, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "301 Moved Permanently")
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

class \nodoc\ _TestNoContentDeleteDoesNotFollow302 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-no-redirect-302"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48168"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(
        h, req.UnexpectedStatus(302, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "302 Found")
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

class \nodoc\ _TestNoContentDeleteDoesNotFollow303 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-no-redirect-303"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48169"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(
        h, req.UnexpectedStatus(303, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "303 See Other")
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

class \nodoc\ _TestNoContentPutFollows307 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/put-redirect-307"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48170"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteSuccessReceiver(h)
    let responder: _Responder =
      {(request: String): String =>
        if request.at("PUT /start HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("307 Temporary Redirect", "/done")
        elseif request.at("PUT /done HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\n\r\n"
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
          req.NoContentRequester.put(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentPutDoesNotFollow301 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/put-no-redirect-301"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48171"
    let url = _TestURL(_TestHost(), port, "/start")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(
        h, req.UnexpectedStatus(301, """{"message":"Moved"}"""))
    let responder = _TestNonFollowedResponder(h, "301 Moved Permanently")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.put(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostMissingLocation307 is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-redirect-missing-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48172"
    let url = _TestURL(_TestHost(), port, "/start")
    let body = """{"error":"no location"}"""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneJSONFailureReceiver(h, req.UnexpectedStatus(307, body))
    let responder: _Responder =
      {(request: String)(body): String =>
        "HTTP/1.1 307 Temporary Redirect\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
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
          req.JSONRequester.post(creds, url, """{"a":1}""", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentDeleteMissingLocation307 is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/delete-redirect-missing-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48173"
    let url = _TestURL(_TestHost(), port, "/start")
    let body = """{"error":"no location"}"""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneDeleteFailureReceiver(h, req.UnexpectedStatus(307, body))
    let responder: _Responder =
      {(request: String)(body): String =>
        "HTTP/1.1 307 Temporary Redirect\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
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
          req.NoContentRequester.delete(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestJSONRequesterPostFollowsMaxRedirects is UnitTest
  fun name(): String =>
    "request-actors/json-requester/post-redirect-max-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48174"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneJSONSuccessReceiver(h, "status", "done")
    let responder =
      _TestHopChainResponder(
        h,
        "307 Temporary Redirect",
        5,
        true
        where method = "POST",
        final_status = "201 Created")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.post(creds, url, """{"a":1}""", receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterFollowsSameOriginRedirect is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-same-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48420"
    let url = _TestURL(host, port, "/original")
    let location = _TestURL(host, port, "/redirected")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckSuccessReceiver(h, true)
    let responder: _Responder =
      {(request: String)(location): String =>
        if request.at("GET /redirected HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          _TestRedirectResponse("301 Moved Permanently", location)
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

class \nodoc\ _TestCheckRequesterFollows302And308 is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-302-and-308"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48421"
    let url = _TestURL(_TestHost(), port, "/step1")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckSuccessReceiver(h, false)
    let responder: _Responder =
      {(request: String): String =>
        if request.at("GET /step1 HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("302 Found", "/step2")
        elseif request.at("GET /step2 HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("308 Permanent Redirect", "/done")
        elseif request.at("GET /done HTTP/1.1\r\n", 0) then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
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

class \nodoc\ _TestCheckRequesterRefusesCrossOriginRedirect is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-cross-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48422", "/start")
    let location = _TestURL(host, "48423", "/x")
    let target: String val = "https://" + host + ":48423"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_secret")?, ssl_ctx' = sslctx)
    let receiver =
      _TestOneCheckFailureReceiver(
        h,
        req.RedirectRefused(
          307, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestRedirectResponse("307 Temporary Redirect", location)
      } val
    h.long_test(5_000_000_000)
    let other =
      _MockHTTPListener(
        h,
        "48423",
        sslctx,
        _TestOtherOriginResponder(h),
        {()(h, sslctx, responder, creds, url, receiver) =>
          let first =
            _MockHTTPListener(
              h,
              "48422",
              sslctx,
              responder,
              {()(creds, url, receiver) =>
                req.CheckRequester(creds, url, receiver)
              } val)
          h.dispose_when_done(first)
        } val)
    h.dispose_when_done(other)

class \nodoc\ _TestCheckRequesterFollowsMaxRedirects is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-max-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48424"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckSuccessReceiver(h, true)
    let responder =
      _TestHopChainResponder(
        h,
        "307 Temporary Redirect",
        5,
        true
        where final_status = "204 No Content",
        final_body = "")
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

class \nodoc\ _TestCheckRequesterRefusesTooManyRedirects is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-too-many-hops"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48425"
    let url = _TestURL(_TestHost(), port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneCheckFailureReceiver(
        h, req.RedirectRefused(307, "Too many redirects"))
    let responder =
      _TestHopChainResponder(
        h,
        "307 Temporary Redirect",
        5,
        false
        where final_status = "204 No Content",
        final_body = "")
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

class \nodoc\ _TestCheckRequesterMissingLocation301 is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-missing-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48426"
    let url = _TestURL(_TestHost(), port, "/start")
    let body = """{"error":"no location"}"""
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneCheckFailureReceiver(h, req.UnexpectedStatus(301, body))
    let responder: _Responder =
      {(request: String)(body): String =>
        "HTTP/1.1 301 Moved Permanently\r\n" +
          "Content-Length: " + body.size().string() + "\r\n" +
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

class \nodoc\ _TestCheckRequesterInvalidRedirectLocation is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-invalid-location"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48427"
    let url = _TestURL(_TestHost(), port, "/start")
    let bad_loc = "https://evil.example:99999/y"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneCheckFailureReceiver(
        h,
        req.RedirectRefused(301, "Invalid redirect Location: " + bad_loc))
    let responder: _Responder =
      {(request: String)(bad_loc): String =>
        _TestRedirectResponse("301 Moved Permanently", bad_loc)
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

class \nodoc\ _TestCheckRequesterRelativeRedirect is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-relative"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48428"
    let url = _TestURL(_TestHost(), port, "/dir/original")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckSuccessReceiver(h, true)
    let responder: _Responder =
      {(request: String): String =>
        if request.at("GET /dir/elsewhere HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("GET /dir/original HTTP/1.1\r\n", 0) then
          _TestRedirectResponse("301 Moved Permanently", "elsewhere")
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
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

class \nodoc\ _TestCheckRequesterRefusedRedirectIgnoresParseError is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-cross-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48429", "/start")
    let location = _TestURL(host, "48430", "/x")
    let target: String val = "https://" + host + ":48430"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver =
      _TestOneCheckFailureReceiver(
        h,
        req.RedirectRefused(
          301, "Refused redirect to a different origin: " + target))
    let responder: _Responder =
      {(request: String)(location): String =>
        _TestOversizedRedirectResponse("301 Moved Permanently", location)
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        "48429",
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterFollowedRedirectIgnoresParseError is UnitTest
  fun name(): String =>
    "request-actors/check-requester/redirect-same-origin-oversized"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48431"
    let url = _TestURL(host, port, "/start")
    let target = _TestURL(host, port, "/x")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneCheckSuccessReceiver(h, true)
    let responder: _Responder =
      {(request: String)(target): String =>
        if request.at("GET /x HTTP/1.1\r\n", 0) then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          _TestOversizedRedirectResponse("301 Moved Permanently", target)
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
