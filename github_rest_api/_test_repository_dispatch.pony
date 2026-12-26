use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryDispatchTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[req.Deleted](
      "repository-dispatch/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        CreateRepositoryDispatch._apply_at(
          "https://example.invalid", "", "r", "event", creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "repository-dispatch/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        CreateRepositoryDispatch._apply_at(
          "https://example.invalid", "o", ".", "event", creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "repository-dispatch/template",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        CreateRepositoryDispatch._apply_at(
          "https://bad{", "o", "r", "event", creds)
      } val))
    _invalid_url(test, "query", "?x=1")
    _invalid_url(test, "fragment", "#details")
    test(_TestRepositoryDispatch("48887", 204))
    test(_TestRepositoryDispatch("48888", 200))
    test(_TestRepositoryDispatch("48889", 422))
    test(_TestRepositoryDispatch("48890", 301))
    test(_TestRepositoryDispatch("48891", 302))
    test(_TestRepositoryDispatch("48892", 303))
    test(_TestNoContentPostRedirects)
    test(_TestNoContentPostCrossOrigin)
    test(_TestNoContentPostLimit("48899", true))
    test(_TestNoContentPostLimit("48900", false))
    test(_TestNoContentEmpty("48896", "PUT"))
    test(_TestNoContentEmpty("48897", "DELETE"))

  fun _invalid_url(test: PonyTest, key: String, suffix: String) =>
    test(_TestInvalidPathSegmentError[req.Deleted](
      "repository-dispatch/" + key,
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials)(suffix): Promise[req.DeletedOrError] =>
        try
          let data = _TestRepositoryJSON("x")
            .update("url", "https://example.invalid/repos/o/r" + suffix)
          RepositoryJSONConverter(JSONNav(data), creds)?
            .create_dispatch("event")
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ iso _TestRepositoryDispatch is UnitTest
  let _port: String
  let _status: U16

  new iso create(port: String, status: U16) =>
    _port = port
    _status = status

  fun name(): String => "repository-dispatch/" + _status.string()

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let status = _status
    let responder: _Responder =
      {(request: String): String =>
        if not request.at("POST /mock/dispatches HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 204 then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif (status >= 301) and (status <= 303) then
          _TestRedirectResponse(status.string() + " Redirect", "/other")
        else
          "HTTP/1.1 " + status.string() +
            " Response\r\nContent-Length: 4\r\n\r\noops"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status) =>
          repo.create_dispatch("build")
            .next[None]({(result: req.DeletedOrError) =>
              match result
              | req.Deleted if status == 204 => None
              | let e: req.UnexpectedStatus if status != 204 =>
                let body =
                  if (status == 200) or (status == 422) then "oops" else "" end
                _TestAssertRequestError(
                  h, req.UnexpectedStatus(status, body), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentPostRedirects is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/post-redirect-307-and-308"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48893"
    let url = _TestURL(_TestHost(), port, "/dir/old")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root),
        _TestToken("ghp_user")?,
        sslctx)
    let receiver = _TestOneDeleteSuccessReceiver(h)
    let body = """{"event_type":"bâtir"}"""
    let length: String = "\r\ncontent-length: " + body.size().string() + "\r\n"
    let responder: _Responder =
      {(request: String): String =>
        if not
          (request.contains("\r\nauthorization: Bearer ghp_user\r\n") and
          request.contains("\r\ncontent-type: application/json\r\n") and
          request.contains(length) and
          request.contains("\r\n\r\n" + body))
        then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("POST /dir/old HTTP/1.1\r\n") then
          _TestRedirectResponse("307 Temporary Redirect", "mid")
        elseif request.at("POST /dir/mid HTTP/1.1\r\n") then
          _TestRedirectResponse("308 Permanent Redirect", "/done")
        elseif request.at("POST /done HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {() => req.NoContentRequester.post(creds, url, body, receiver) } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentPostCrossOrigin is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/post-redirect-cross-origin"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let url = _TestURL(host, "48894", "/start")
    let location = _TestURL(host, "48895", "/x")
    let target: String val = "https://" + host + ":48895"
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
        "48895",
        sslctx,
        _TestOtherOriginResponder(h),
        {()(h, sslctx, responder, creds, url, receiver) =>
          let first =
            _MockHTTPListener(
              h,
              "48894",
              sslctx,
              responder,
              {()(creds, url, receiver) =>
                req.NoContentRequester.post(creds, url, "{}", receiver)
              } val)
          h.dispose_when_done(first)
        } val)
    h.dispose_when_done(other)

class \nodoc\ iso _TestNoContentEmpty is UnitTest
  let _port: String
  let _method: String

  new iso create(port: String, method: String) =>
    _port = port
    _method = method

  fun name(): String =>
    "request-actors/no-content-requester/empty-" + _method.lower()

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let url = _TestURL(_TestHost(), _port, "/empty")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver = _TestOneDeleteSuccessReceiver(h)
    let method = _method
    let responder: _Responder =
      {(request: String): String =>
        if
          request.at(method + " /empty HTTP/1.1\r\n") and
          request.contains("\r\ncontent-length: 0\r\n") and
          not request.contains("\r\ncontent-type:") and
          request.at("\r\n\r\n", -4)
        then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {() =>
          if method == "PUT" then
            req.NoContentRequester.put(creds, url, receiver)
          else
            req.NoContentRequester.delete(creds, url, receiver)
          end
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestNoContentPostLimit is UnitTest
  let _port: String
  let _success: Bool

  new iso create(port: String, success: Bool) =>
    _port = port
    _success = success

  fun name(): String =>
    "request-actors/no-content-requester/post-redirect-" +
      if _success then "max-hops" else "too-many-hops" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let url = _TestURL(_TestHost(), _port, "/hop/0")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let receiver: req.DeleteResultReceiver =
      if _success then
        _TestOneDeleteSuccessReceiver(h)
      else
        _TestOneDeleteFailureReceiver(
          h, req.RedirectRefused(307, "Too many redirects"))
      end
    let responder =
      _TestHopChainResponder(
        h,
        "307 Temporary Redirect",
        5,
        _success
        where method = "POST",
        final_status = "204 No Content",
        final_body = "")
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {() => req.NoContentRequester.post(creds, url, "{}", receiver) } val)
    h.dispose_when_done(listener)
