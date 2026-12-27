use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CreateGitTagTests
  fun tests(test: PonyTest) =>
    test(_TestCreateGitTag("50110", 201))
    test(_TestCreateGitTag("50111", 201 where oo = true))
    test(_TestCreateGitTag("50112", 201 where redirect = true))
    test(_TestCreateGitTag("50113", 200))
    test(_TestCreateGitTag("50114", 409))
    test(_TestCreateGitTag("50115", 422 where oo = true))
    test(_TestCreateGitTag("50116", 201 where malformed = true))
    test(_TestInvalidPathSegmentError[GitTag](
      "create-git-tag/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at(
          "https://example.invalid", ".", "r", "n", "m", "id", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "create-git-tag/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at(
          "https://example.invalid", "o", "..", "n", "m", "id", creds)
      } val))
    test(_TestInvalidWriteTemplate[GitTag](
      "create-git-tag/template",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at("https://bad{", "o", "r", "n", "m", "id", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "create-git-tag/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .create_git_tag("n", "m", "id")
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "create-git-tag/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .create_git_tag("n", "m", "id")
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ iso _TestCreateGitTag is UnitTest
  let _port: String
  let _status: U16
  let _oo: Bool
  let _redirect: Bool
  let _malformed: Bool

  new iso create(
    port: String,
    status: U16,
    oo: Bool = false,
    redirect: Bool = false,
    malformed: Bool = false)
  =>
    _port = port
    _status = status
    _oo = oo
    _redirect = redirect
    _malformed = malformed

  fun name(): String =>
    "create-git-tag/" + _status.string() +
      if _oo then "/oo"
      elseif _redirect then "/redirect"
      elseif _malformed then "/malformed"
      else ""
      end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_user")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let status = _status
    let oo = _oo
    let redirect = _redirect
    let malformed = _malformed
    let path = if oo then "/mock/git/tags" else "/repos/o/r/git/tags" end
    let body: String val =
      if malformed then "{}"
      elseif status >= 400 then "oops"
      else _GitTagTests.data().print()
      end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        let expected =
          """{"tag":"v1","message":"m","object":"id","type":"commit"}"""
        h.assert_true(_TestWriteBodyMatches(request, expected))
        if redirect then
          if request.at("POST " + path + " HTTP/1.1\r\n") then
            return _TestRedirectResponse("307 Temporary Redirect", "/mid")
          elseif request.at("POST /mid HTTP/1.1\r\n") then
            return _TestRedirectResponse("308 Permanent Redirect", "/done")
          end
          h.assert_true(request.at("POST /done HTTP/1.1\r\n"))
        else
          h.assert_true(request.at("POST " + path + " HTTP/1.1\r\n"))
        end
        "HTTP/1.1 " + status.string() + " Test\r\nContent-Length: " +
          body.size().string() + "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, body, malformed) =>
          let result =
            if oo then repo.create_git_tag("v1", "m", "id")
            else CreateGitTag._apply_at(url, "o", "r", "v1", "m", "id", creds)
            end
          result.next[None]({(value: GitTagOrError) =>
            match value
            | let item: GitTag if (status == 201) and not malformed =>
              h.assert_eq[String]("tag-sha", item.sha)
              h.assert_eq[String]("target-sha", item.object_sha)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if status != 201 =>
              let expected = req.UnexpectedStatus(status, body)
              _TestAssertRequestError(h, expected, e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
