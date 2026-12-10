use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _TestCredentialsConverter
  is req.JSONConverter[req.Credentials]
  """
  Returns the credentials it is given, so a test can check which credentials
  a receiver passed to its converter.
  """
  fun apply(json: JSONNav, creds: req.Credentials): req.Credentials =>
    creds

primitive \nodoc\ _TestOKOrRedirectResponse
  """
  A 200 response with `body`. A request for any path other than `/redirected`
  gets a redirect to `location` instead when `redirect` is true.
  """
  fun apply(
    request: String,
    body: String,
    redirect: Bool,
    location: String)
    : String
  =>
    if redirect and (not request.contains("GET /redirected")) then
      _TestRedirectResponse("301 Moved Permanently", location)
    else
      "HTTP/1.1 200 OK\r\n" +
        "Content-Length: " + body.size().string() + "\r\n" +
        "\r\n" +
        body
    end

primitive \nodoc\ _TestReceiverCredentialsCheck
  """
  Passes the test when `actual` is `expected`, the credentials the request was
  sent with, and fails it otherwise.
  """
  fun apply(
    h: TestHelper,
    expected: req.Credentials,
    actual: (req.Credentials | None))
  =>
    match \exhaustive\ actual
    | let c: req.Credentials =>
      h.assert_true(
        c is expected,
        "the converter got other credentials than the request used")
      h.complete(c is expected)
    | None =>
      h.fail("the result holds no item")
      h.complete(false)
    end

primitive \nodoc\ _TestReceiverCredentialsJSON
  """
  Sends a request with `JSONRequester.get` through a `ResultReceiver` whose
  converter returns the credentials it is given, and checks that they are the
  request's.
  """
  fun apply(h: TestHelper, port: String, redirect: Bool) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, port, "/original")
    let location = _TestURL(host, port, "/redirected")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let p = Promise[(req.Credentials | req.RequestError)]
    p.next[None](
      {(result: (req.Credentials | req.RequestError))(h, creds) =>
        match \exhaustive\ result
        | let c: req.Credentials => _TestReceiverCredentialsCheck(h, creds, c)
        | let e: req.RequestError =>
          h.fail("request failed: " + e.message())
          h.complete(false)
        end
      })
    let receiver =
      req.ResultReceiver[req.Credentials](p, _TestCredentialsConverter)
    let responder: _Responder =
      {(request: String)(redirect, location): String =>
        _TestOKOrRedirectResponse(request, "{}", redirect, location)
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

primitive \nodoc\ _TestReceiverCredentialsPaginated
  """
  Sends a request with `LinkedJSONRequester` through a
  `PaginatedResultReceiver` whose item converter returns the credentials it is
  given, and checks that they are the request's.
  """
  fun apply(h: TestHelper, port: String, redirect: Bool) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, port, "/original")
    let location = _TestURL(host, port, "/redirected")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let p = Promise[(PaginatedList[req.Credentials] | req.RequestError)]
    p.next[None](
      {(result: (PaginatedList[req.Credentials] | req.RequestError))
        (h, creds)
      =>
        match \exhaustive\ result
        | let page: PaginatedList[req.Credentials] =>
          _TestReceiverCredentialsCheck(h, creds, try page.results(0)? end)
        | let e: req.RequestError =>
          h.fail("request failed: " + e.message())
          h.complete(false)
        end
      })
    let receiver =
      PaginatedResultReceiver[req.Credentials](
        p, PaginatedListJSONConverter[req.Credentials](
          _TestCredentialsConverter))
    let responder: _Responder =
      {(request: String)(redirect, location): String =>
        _TestOKOrRedirectResponse(request, "[{}]", redirect, location)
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

class \nodoc\ _TestReceiverCredentialsResultReceiver is UnitTest
  fun name(): String => "receiver-credentials/result-receiver"

  fun ref apply(h: TestHelper) ? =>
    _TestReceiverCredentialsJSON(h, "48258" where redirect = false)?

class \nodoc\ _TestReceiverCredentialsResultReceiverRedirect is UnitTest
  fun name(): String => "receiver-credentials/result-receiver-redirect"

  fun ref apply(h: TestHelper) ? =>
    _TestReceiverCredentialsJSON(h, "48259" where redirect = true)?

class \nodoc\ _TestReceiverCredentialsPaginatedReceiver is UnitTest
  fun name(): String => "receiver-credentials/paginated-result-receiver"

  fun ref apply(h: TestHelper) ? =>
    _TestReceiverCredentialsPaginated(h, "48260" where redirect = false)?

class \nodoc\ _TestReceiverCredentialsPaginatedRedirect is UnitTest
  fun name(): String =>
    "receiver-credentials/paginated-result-receiver-redirect"

  fun ref apply(h: TestHelper) ? =>
    _TestReceiverCredentialsPaginated(h, "48261" where redirect = true)?

class \nodoc\ _TestReceiverCredentialsSearchReceiver is UnitTest
  """
  A `SearchResultReceiver` gives its item converter the credentials that
  `LinkedJSONRequester` sent the request with.
  """
  fun name(): String => "receiver-credentials/search-result-receiver"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48262"
    let url = _TestURL(host, port, "/search")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let p = Promise[(SearchResults[req.Credentials] | req.RequestError)]
    p.next[None](
      {(result: (SearchResults[req.Credentials] | req.RequestError))
        (h, creds)
      =>
        match \exhaustive\ result
        | let results: SearchResults[req.Credentials] =>
          _TestReceiverCredentialsCheck(h, creds, try results.items(0)? end)
        | let e: req.RequestError =>
          h.fail("request failed: " + e.message())
          h.complete(false)
        end
      })
    let receiver =
      SearchResultReceiver[req.Credentials](
        p, PaginatedSearchJSONConverter[req.Credentials](
          _TestCredentialsConverter))
    let responder: _Responder =
      {(request: String): String =>
        _TestOKOrRedirectResponse(
          request,
          """{"total_count":1,"incomplete_results":false,"items":[{}]}""",
          false,
          "")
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
