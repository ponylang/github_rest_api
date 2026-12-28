use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryFileDeletionTests
  fun tests(test: PonyTest) =>
    test(_TestFileDeletionInvalid)
    for (oo, port) in [(false, U16(51610)); (true, U16(51620))].values() do
      test(_TestFileDeletionResponse(port.string(), oo, 200))
      test(_TestFileDeletionResponse(
        (port + 1).string(), oo, 200 where malformed = true))
      test(_TestFileDeletionResponse(
        (port + 2).string(), oo, 200 where redirect = true))
      var next_port = port + 3
      for status in [as U16: 204; 404; 409; 422; 503].values() do
        test(_TestFileDeletionResponse(next_port.string(), oo, status))
        next_port = next_port + 1
      end
    end
    let prefix = "file-delete/"
    test(_TestInvalidWriteTemplate[RepositoryFileDeletion](
      prefix + "template",
      {(creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        DeleteRepositoryFile._apply_at(
          "https://bad{", "o", "r", "a", "old", "m", creds)
      } val))
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "")].values()
    do
      test(_TestInvalidPathSegmentError[RepositoryFileDeletion](
        prefix + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[RepositoryFileDeletionOrError]
        =>
          DeleteRepositoryFile._apply_at(
            "https://x", owner, repo, "a", "old", "m", creds)
        } val))
    end
    for (label, path) in
      [ ("empty", "")
        ("leading", "/a")
        ("trailing", "a/")
        ("doubled", "a//b")
        ("dot", "a/./b")
        ("parent", "a/../b") ].values()
    do
      let msg =
        if path == "" then "File path cannot be empty"
        else "Path component cannot be empty, \".\", or \"..\""
        end
      test(_TestInvalidPathSegmentError[RepositoryFileDeletion](
        prefix + label,
        msg,
        {(creds: req.Credentials)(path)
          : Promise[RepositoryFileDeletionOrError]
        =>
          DeleteRepositoryFile._apply_at(
            "https://x", "o", "r", path, "old", "m", creds)
        } val))
    end
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[RepositoryFileDeletion](
        prefix + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[RepositoryFileDeletionOrError]
        =>
          try
            let repo = _WorkflowDispatchTests.repo("https://x" + suffix, creds)?
            repo.delete_file("a", "old", "m")
          else
            Promise[RepositoryFileDeletionOrError]
              .> apply(req.ConversionFailed)
          end
        } val))
    end

class \nodoc\ iso _TestFileDeletionInvalid is UnitTest
  fun name(): String => "file-delete/invalid"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    for value in
      [ JSONObject
        JSONObject.update("commit", None)
        JSONObject.update("commit", false)
        JSONObject.update("commit", JSONObject)
        JSONObject.update("commit", JSONObject.update("sha", None))
        JSONObject.update("commit", JSONObject.update("sha", false)) ].values()
    do
      try
        RepositoryFileDeletionJSONConverter(JSONNav(value), creds)?
        h.fail("accepted " + value.print())
      end
    end

class \nodoc\ iso _TestFileDeletionResponse is UnitTest
  let _port: String
  let _oo: Bool
  let _redirect: Bool
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    oo: Bool,
    status: U16,
    malformed: Bool = false,
    redirect: Bool = false)
  =>
    _port = port
    _oo = oo
    _redirect = redirect
    _status = status
    _malformed = malformed

  fun name(): String =>
    "file-delete/" + (if _oo then "oo/" else "functional/" end) +
      _status.string() +
      if _malformed then "/malformed"
      elseif _redirect then "/redirect"
      else ""
      end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_user")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let oo = _oo
    let redirect = _redirect
    let status = _status
    let malformed = _malformed
    let body: String val =
      if malformed then """{"content":null,"commit":{}}"""
      elseif status == 200 then
        """{"content":null,"commit":{"sha":"commit-id"}}"""
      elseif status == 204 then ""
      else "failure"
      end
    let path = if oo then "/mock" else "/repos/o/r" end
    let expected = """{"sha":"old","message":"m"}"""
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        h.assert_true(_TestWriteBodyMatches(request, expected))
        if request.at("DELETE " + path + "/contents/lib%2Fa HTTP/1.1\r\n") then
          if redirect then
            return _TestRedirectResponse("307 Temporary Redirect", "/mid")
          end
        elseif redirect and request.at("DELETE /mid HTTP/1.1\r\n") then
          return _TestRedirectResponse("308 Permanent Redirect", "/done")
        else
          h.assert_true(redirect and request.at("DELETE /done HTTP/1.1\r\n"))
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
            if oo then repo.delete_file("lib/a", "old", "m")
            else
              DeleteRepositoryFile._apply_at(
                url, "o", "r", "lib/a", "old", "m", creds)
            end
          result.next[None]({(value: RepositoryFileDeletionOrError) =>
            match value
            | let deletion: RepositoryFileDeletion if not malformed =>
              h.assert_eq[U16](200, status)
              h.assert_eq[String]("commit-id", deletion.commit_sha)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if status != 200 =>
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("accepted malformed response")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
