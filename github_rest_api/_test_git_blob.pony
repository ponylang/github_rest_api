use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _GitBlobTests
  fun data(): JSONObject =>
    JSONObject.update("sha", "blob-sha")
      .update("url", "blob-url")
      .update("node_id", "node")
      .update("size", I64(4))
      .update("content", "YWJj\nZA==\n")
      .update("encoding", "base64")

  fun tests(test: PonyTest) =>
    test(_TestGitBlobFields)
    test(_TestGitBlobResponse("50302", false, 200))
    test(_TestGitBlobResponse("50303", true, 200))
    test(_TestGitBlobResponse("50304", false, 404))
    test(_TestGitBlobResponse("50305", true, 409))
    test(_TestGitBlobResponse("50306", false, 200, true))
    test(_TestInvalidPathSegmentError[GitBlob](
      "git-blob/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        GetGitBlob._apply_at("https://example.invalid", "", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitBlob](
      "git-blob/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        GetGitBlob._apply_at("https://example.invalid", "o", "..", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitBlob](
      "git-blob/empty",
      "Blob SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        GetGitBlob._apply_at("https://example.invalid", "o", "r", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitBlob](
      "git-blob/dot",
      "Blob SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        GetGitBlob._apply_at("https://example.invalid", "o", "r", ".", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitBlob](
      "git-blob/dotdot",
      "Blob SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        GetGitBlob._apply_at("https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitBlob](
      "git-blob/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .get_git_blob("abc")
        else
          Promise[GitBlobOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitBlob](
      "git-blob/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .get_git_blob("abc")
        else
          Promise[GitBlobOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[GitBlob](
      "git-blob/template",
      {(creds: req.Credentials): Promise[GitBlobOrError] =>
        GetGitBlob._apply_at("https://bad{", "o", "r", "abc", creds)
      } val))

class \nodoc\ iso _TestGitBlobFields is UnitTest
  fun name(): String => "git-blob/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _GitBlobTests.data()
    let item = GitBlobJSONConverter(JSONNav(data), creds)?
    h.assert_eq[String]("blob-sha", item.sha)
    h.assert_eq[String]("blob-url", item.url)
    h.assert_eq[String]("node", item.node_id)
    h.assert_eq[I64](4, item.size)
    h.assert_eq[String]("YWJj\nZA==\n", item.content)
    h.assert_eq[String]("base64", item.encoding)

    let empty = data.update("content", "").update("size", I64(0))
    let result = GitBlobJSONConverter(JSONNav(empty), creds)?
    h.assert_eq[String]("", result.content)
    h.assert_eq[I64](0, result.size)

    let other = data.update("encoding", "future").update("content", "abcd")
    let future = GitBlobJSONConverter(JSONNav(other), creds)?
    h.assert_eq[String]("future", future.encoding)
    h.assert_eq[String]("abcd", future.content)

    for key in
      ["sha"; "url"; "node_id"; "size"; "content"; "encoding"].values()
    do
      _reject(h, creds, data.remove(key))
      _reject(h, creds, data.update(key, false))
      _reject(h, creds, data.update(key, None))
    end

  fun _reject(h: TestHelper, creds: req.Credentials, data: JSONObject) =>
    try
      GitBlobJSONConverter(JSONNav(data), creds)?
      h.fail("accepted invalid blob " + data.print())
    end

class \nodoc\ iso _TestGitBlobResponse is UnitTest
  let _port: String
  let _oo: Bool
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    oo: Bool,
    status: U16,
    malformed: Bool = false)
  =>
    _port = port
    _oo = oo
    _status = status
    _malformed = malformed

  fun name(): String =>
    "git-blob/" + (if _oo then "oo/" else "get/" end) +
      _status.string() + if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let oo = _oo
    let status = _status
    let malformed = _malformed
    let data = _GitBlobTests.data()
    let body: String val =
      if status != 200 then
        "oops"
      elseif malformed then
        data.remove("content").print()
      else
        data.print()
      end
    let responder: _Responder =
      {(request: String): String =>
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
        {()(h, oo, status, malformed) =>
          let result =
            if oo then repo.get_git_blob("abc")
            else GetGitBlob._apply_at(url, "o", "r", "abc", creds)
            end
          result.next[None]({(value: GitBlobOrError) =>
            match value
            | let item: GitBlob if (status == 200) and not malformed =>
              h.assert_eq[String]("blob-sha", item.sha)
              h.assert_eq[String]("YWJj\nZA==\n", item.content)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if status != 200 =>
              let expected = req.UnexpectedStatus(status, "oops")
              _TestAssertRequestError(h, expected, e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
