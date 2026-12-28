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
    _cases(test, "file-create/", true, 51510, 201, 200)
    _cases(test, "file-update/", false, 51410, 200, 201)

  fun _cases(
    test: PonyTest,
    prefix: String,
    creating: Bool,
    first: U16,
    ok: U16,
    unexpected: U16)
  =>
    for (oo, port) in [(false, first); (true, first + 9)].values() do
      let sha: (String | None) = if creating then None else "old" end
      test(_TestFileUpdateResponse(port.string(), oo, sha, ok))
      test(_TestFileUpdateResponse(
        (port + 1).string(), oo, sha, ok where malformed = true))
      test(_TestFileUpdateResponse((port + 2).string(), oo, sha, unexpected))
      test(_TestFileUpdateResponse((port + 3).string(), oo, sha, 404))
      test(_TestFileUpdateResponse((port + 4).string(), oo, sha, 409))
      test(_TestFileUpdateResponse((port + 5).string(), oo, sha, 422))
      test(_TestFileUpdateResponse(
        (port + 6).string(), oo, sha, ok where redirect = true))
      if not creating then
        test(_TestFileUpdateResponse((port + 7).string(), oo, "", 200))
        test(_TestFileUpdateResponse((port + 8).string(), oo, "", 201))
      end
    end
    test(_TestInvalidWriteTemplate[RepositoryFileUpdate](
      prefix + "template",
      {(creds: req.Credentials)(creating): Promise[RepositoryFileUpdateOrError]
      =>
        _RepositoryFileUpdateTests._call(
          creating, "https://bad{", "o", "r", "a", creds)
      } val))
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "")].values()
    do
      test(_TestInvalidPathSegmentError[RepositoryFileUpdate](
        prefix + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(creating, owner, repo)
          : Promise[RepositoryFileUpdateOrError]
        =>
          _RepositoryFileUpdateTests._call(
            creating, "https://x", owner, repo, "a", creds)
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
        prefix + label,
        msg,
        {(creds: req.Credentials)(creating, path)
          : Promise[RepositoryFileUpdateOrError]
        =>
          _RepositoryFileUpdateTests._call(
            creating, "https://x", "o", "r", path, creds)
        } val))
    end
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[RepositoryFileUpdate](
        prefix + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(creating, suffix)
          : Promise[RepositoryFileUpdateOrError]
        =>
          try
            let repo = _WorkflowDispatchTests.repo("https://x" + suffix, creds)?
            if creating then repo.create_file("a", "m", [])
            else repo.update_file("a", "old", "m", [])
            end
          else
            Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

  fun _call(
    creating: Bool,
    base: String,
    owner: String,
    repo: String,
    path: String,
    creds: req.Credentials)
    : Promise[RepositoryFileUpdateOrError]
  =>
    if creating then
      CreateRepositoryFile._apply_at(base, owner, repo, path, "m", [], creds)
    else
      UpdateRepositoryFile._apply_at(
        base, owner, repo, path, "old", "m", [], creds)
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
  let _sha: (String | None)
  let _redirect: Bool
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    oo: Bool,
    sha: (String | None),
    status: U16,
    malformed: Bool = false,
    redirect: Bool = false)
  =>
    _port = port
    _oo = oo
    _sha = sha
    _redirect = redirect
    _status = status
    _malformed = malformed

  fun name(): String =>
    let prefix = if _sha is None then "file-create/" else "file-update/" end
    prefix + (if _oo then "oo/" else "functional/" end) + _status.string() +
      if _malformed then "/malformed"
      elseif _redirect then "/redirect"
      else
        match _sha
        | "" => "/empty-sha"
        else ""
        end
      end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_user")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let oo = _oo
    let sha = _sha
    let redirect = _redirect
    let ok: U16 = if sha is None then 201 else 200 end
    let status = _status
    let malformed = _malformed
    let data = _RepositoryFileUpdateTests.data()
    let body: String val =
      if malformed then data.update("content", None).print()
      elseif (status == 200) or (status == 201) then data.print()
      else "failure"
      end
    let path = if oo then "/mock" else "/repos/o/r" end
    let expected =
      match sha
      | None => """{"message":"m","content":"YWJj"}"""
      | "" => """{"sha":"","message":"m","content":"YWJj"}"""
      else
        """{"sha":"old","message":"m","content":"YWJj"}"""
      end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        h.assert_true(_TestWriteBodyMatches(request, expected))
        if request.at("PUT " + path + "/contents/lib%2Fa HTTP/1.1\r\n") then
          if redirect then
            return _TestRedirectResponse("307 Temporary Redirect", "/mid")
          end
        elseif redirect and request.at("PUT /mid HTTP/1.1\r\n") then
          return _TestRedirectResponse("308 Permanent Redirect", "/done")
        else
          h.assert_true(redirect and request.at("PUT /done HTTP/1.1\r\n"))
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
        {()(h, status, ok, body, malformed) =>
          let bytes = "abc".array()
          let result =
            match \exhaustive\ sha
            | None =>
              if oo then repo.create_file("lib/a", "m", bytes)
              else
                CreateRepositoryFile._apply_at(
                  url, "o", "r", "lib/a", "m", bytes, creds)
              end
            | let old: String =>
              if oo then repo.update_file("lib/a", old, "m", bytes)
              else
                UpdateRepositoryFile._apply_at(
                  url, "o", "r", "lib/a", old, "m", bytes, creds)
              end
            end
          result.next[None]({(value: RepositoryFileUpdateOrError) =>
            match value
            | let file: RepositoryFileUpdate if not malformed =>
              h.assert_eq[U16](ok, status)
              h.assert_eq[String]("lib/a", file.path)
              h.assert_eq[String]("new", file.blob_sha)
              h.assert_eq[String]("commit-id", file.commit_sha)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if status != ok =>
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("accepted malformed response")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
