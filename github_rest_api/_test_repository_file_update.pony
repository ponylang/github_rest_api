use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryFileUpdateTests
  fun data(): JSONObject =>
    JSONObject
      .update(
        "content", JSONObject.update("path", "lib/a").update("sha", "new"))
      .update("commit", JSONObject.update("sha", "commit-id"))

  fun tests(test: PonyTest) =>
    test(_TestFileUpdateInvalid)
    for (oo, port) in [(false, U16(51410)); (true, U16(51416))].values() do
      test(_TestFileUpdateResponse(port.string(), oo, 200))
      test(_TestFileUpdateResponse((port + 1).string(), oo, 200, true))
      test(_TestFileUpdateResponse((port + 2).string(), oo, 201))
      test(_TestFileUpdateResponse((port + 3).string(), oo, 404))
      test(_TestFileUpdateResponse((port + 4).string(), oo, 409))
      test(_TestFileUpdateResponse((port + 5).string(), oo, 422))
    end
    test(_TestInvalidWriteTemplate[RepositoryFileUpdate](
      "file-update/template",
      {(creds: req.Credentials): Promise[RepositoryFileUpdateOrError] =>
        UpdateRepositoryFile._apply_at(
          "https://bad{", "o", "r", "a", "old", "m", [], creds)
      } val))
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "")].values()
    do
      test(_TestInvalidPathSegmentError[RepositoryFileUpdate](
        "file-update/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[RepositoryFileUpdateOrError]
        =>
          UpdateRepositoryFile._apply_at(
            "https://x", owner, repo, "a", "old", "m", [], creds)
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
      test(_TestInvalidPathSegmentError[RepositoryFileUpdate](
        "file-update/" + label,
        msg,
        {(creds: req.Credentials)(path): Promise[RepositoryFileUpdateOrError] =>
          UpdateRepositoryFile._apply_at(
            "https://x", "o", "r", path, "old", "m", [], creds)
        } val))
    end
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[RepositoryFileUpdate](
        "file-update/" + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[RepositoryFileUpdateOrError]
        =>
          try
            _WorkflowDispatchTests.repo("https://x" + suffix, creds)?
              .update_file("a", "old", "m", [])
          else
            Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

class \nodoc\ iso _TestFileUpdateInvalid is UnitTest
  fun name(): String => "file-update/invalid"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _RepositoryFileUpdateTests.data()
    for key in data.keys() do
      let obj = JSONNav(data)(key).as_object()?
      for field in obj.keys() do
        let invalid =
          [obj.remove(field); obj.update(field, None); obj.update(field, false)]
        for value in invalid.values() do
          try
            RepositoryFileUpdateJSONConverter(
              JSONNav(data.update(key, value)), creds)?
            h.fail("accepted invalid " + key + "." + field)
          end
        end
      end
      for value in [data.remove(key); data.update(key, None)].values() do
        try
          RepositoryFileUpdateJSONConverter(JSONNav(value), creds)?
          h.fail("accepted invalid " + key)
        end
      end
    end

class \nodoc\ iso _TestFileUpdateResponse is UnitTest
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
    "file-update/" + (if _oo then "oo/" else "functional/" end) +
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
    let data = _RepositoryFileUpdateTests.data()
    let body: String val =
      if malformed then data.update("content", None).print()
      elseif (status == 200) or (status == 201) then data.print()
      else "failure"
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
        {()(h, status, body, malformed) =>
          let result =
            if oo then
              repo.update_file("lib/a", "old", "m", [])
            else
              UpdateRepositoryFile._apply_at(
                url, "o", "r", "lib/a", "old", "m", [], creds)
            end
          result.next[None]({(value: RepositoryFileUpdateOrError) =>
            match value
            | let file: RepositoryFileUpdate if not malformed =>
              h.assert_eq[U16](200, status)
              h.assert_eq[String]("lib/a", file.path)
              h.assert_eq[String]("new", file.blob_sha)
              h.assert_eq[String]("commit-id", file.commit_sha)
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
