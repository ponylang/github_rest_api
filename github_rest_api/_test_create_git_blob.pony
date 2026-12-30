use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CreateGitBlobTests
  fun tests(test: PonyTest) =>
    test(_TestGitBlobSummaryFields)
    test(_TestCreateGitBlob("53310", 201))
    test(_TestCreateGitBlob("53311", 201 where oo = true))
    test(_TestCreateGitBlob("53312", 201 where redirect = true))
    test(_TestCreateGitBlob("53313", 200))
    test(_TestCreateGitBlob("53314", 409 where empty = true))
    test(_TestCreateGitBlob("53315", 422 where oo = true, empty = true))
    test(_TestCreateGitBlob("53316", 201 where malformed = true))
    test(_TestInvalidPathSegmentError[GitBlobSummary](
      "create-git-blob/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitBlobSummaryOrError] =>
        CreateGitBlob._apply_at(
          "https://example.invalid", ".", "r", "x".array(), creds)
      } val))
    test(_TestInvalidPathSegmentError[GitBlobSummary](
      "create-git-blob/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitBlobSummaryOrError] =>
        CreateGitBlob._apply_at(
          "https://example.invalid", "o", "..", "x".array(), creds)
      } val))
    test(_TestInvalidWriteTemplate[GitBlobSummary](
      "create-git-blob/template",
      {(creds: req.Credentials): Promise[GitBlobSummaryOrError] =>
        CreateGitBlob._apply_at("https://bad{", "o", "r", "x".array(), creds)
      } val))
    test(_TestInvalidPathSegmentError[GitBlobSummary](
      "create-git-blob/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitBlobSummaryOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .create_git_blob("x".array())
        else
          Promise[GitBlobSummaryOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitBlobSummary](
      "create-git-blob/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitBlobSummaryOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .create_git_blob("x".array())
        else
          Promise[GitBlobSummaryOrError] .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ iso _TestGitBlobSummaryFields is UnitTest
  fun name(): String => "create-git-blob/fields"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    let data = JSONObject.update("sha", "abc").update("url", "blob-url")
    for key in ["sha"; "url"].values() do
      _reject(h, creds, data.remove(key))
      _reject(h, creds, data.update(key, None))
      _reject(h, creds, data.update(key, false))
    end

  fun _reject(h: TestHelper, creds: req.Credentials, data: JSONObject) =>
    try
      GitBlobSummaryJSONConverter(JSONNav(data), creds)?
      h.fail("accepted invalid blob summary " + data.print())
    end

class \nodoc\ iso _TestCreateGitBlob is UnitTest
  let _port: String
  let _status: U16
  let _oo: Bool
  let _empty: Bool
  let _redirect: Bool
  let _malformed: Bool

  new iso create(
    port: String,
    status: U16,
    oo: Bool = false,
    empty: Bool = false,
    redirect: Bool = false,
    malformed: Bool = false)
  =>
    _port = port
    _status = status
    _oo = oo
    _empty = empty
    _redirect = redirect
    _malformed = malformed

  fun name(): String =>
    "create-git-blob/" + _status.string() +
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
    let empty = _empty
    let bytes: Array[U8] val =
      if empty then "".array() else [0; 255; 251; 253] end
    let redirect = _redirect
    let malformed = _malformed
    let path = if oo then "/mock/git/blobs" else "/repos/o/r/git/blobs" end
    let body: String val =
      if malformed then "{}"
      elseif status >= 400 then "oops"
      else """{"sha":"abc","url":"blob-url"}"""
      end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        let expected =
          if empty then
            """{"content":"","encoding":"base64"}"""
          else
            """{"content":"AP/7/Q==","encoding":"base64"}"""
          end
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
            if oo then
              repo.create_git_blob(bytes)
            else
              CreateGitBlob._apply_at(url, "o", "r", bytes, creds)
            end
          result.next[None]({(value: GitBlobSummaryOrError) =>
            match value
            | let item: GitBlobSummary if (status == 201) and not malformed =>
              h.assert_eq[String]("abc", item.sha)
              h.assert_eq[String]("blob-url", item.url)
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
