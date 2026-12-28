use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _GenerateReleaseNotesTests
  fun data(): JSONObject =>
    JSONObject.update("name", "v1").update("body", "## Changes\n\n* One\n")

  fun tests(test: PonyTest) =>
    test(_TestGeneratedReleaseNotesFields)
    test(_TestGeneratedReleaseNotesResponse("50412", false, 200))
    test(_TestGeneratedReleaseNotesResponse("50413", true, 200))
    test(_TestGeneratedReleaseNotesResponse("50414", false, 404))
    test(_TestGeneratedReleaseNotesResponse("50415", true, 201))
    test(_TestGeneratedReleaseNotesResponse("50416", false, 200, true))
    test(_TestInvalidPathSegmentError[GeneratedReleaseNotes](
      "generate-release-notes/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GeneratedReleaseNotesOrError] =>
        GenerateReleaseNotes._apply_at(
          "https://example.invalid", "", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GeneratedReleaseNotes](
      "generate-release-notes/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GeneratedReleaseNotesOrError] =>
        GenerateReleaseNotes._apply_at(
          "https://example.invalid", "o", "..", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GeneratedReleaseNotes](
      "generate-release-notes/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GeneratedReleaseNotesOrError] =>
        try
          _ReleaseTestRepository("https://example.invalid?x", creds)?
            .generate_release_notes("abc")
        else
          Promise[GeneratedReleaseNotesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GeneratedReleaseNotes](
      "generate-release-notes/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GeneratedReleaseNotesOrError] =>
        try
          _ReleaseTestRepository("https://example.invalid#x", creds)?
            .generate_release_notes("abc")
        else
          Promise[GeneratedReleaseNotesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[GeneratedReleaseNotes](
      "generate-release-notes/oo-template",
      {(creds: req.Credentials): Promise[GeneratedReleaseNotesOrError] =>
        try
          _ReleaseTestRepository("https://bad{", creds)?
            .generate_release_notes("abc")
        else
          Promise[GeneratedReleaseNotesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[GeneratedReleaseNotes](
      "generate-release-notes/template",
      {(creds: req.Credentials): Promise[GeneratedReleaseNotesOrError] =>
        GenerateReleaseNotes._apply_at("https://bad{", "o", "r", "abc", creds)
      } val))

class \nodoc\ iso _TestGeneratedReleaseNotesFields is UnitTest
  fun name(): String => "generate-release-notes/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _GenerateReleaseNotesTests.data()
    let item = GeneratedReleaseNotesJSONConverter(JSONNav(data), creds)?
    h.assert_eq[String]("v1", item.name)
    h.assert_eq[String]("## Changes\n\n* One\n", item.body)
    let empty = JSONNav(data.update("body", ""))
    let result = GeneratedReleaseNotesJSONConverter(empty, creds)?
    h.assert_eq[String]("", result.body)
    for key in ["name"; "body"].values() do
      _reject(h, creds, data.remove(key))
      _reject(h, creds, data.update(key, false))
      _reject(h, creds, data.update(key, None))
    end

  fun _reject(h: TestHelper, creds: req.Credentials, data: JSONObject) =>
    try
      GeneratedReleaseNotesJSONConverter(JSONNav(data), creds)?
      h.fail("accepted invalid preview " + data.print())
    end

class \nodoc\ iso _TestGeneratedReleaseNotesResponse is UnitTest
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
    "generate-release-notes/" + (if _oo then "oo/" else "functional/" end) +
      _status.string() + if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _ReleaseTestRepository(url, creds)?
    let oo = _oo
    let status = _status
    let malformed = _malformed
    let data = _GenerateReleaseNotesTests.data()
    let body: String val =
      if status != 200 then
        "oops"
      elseif malformed then
        data.remove("body").print()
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
            if oo then repo.generate_release_notes("abc")
            else GenerateReleaseNotes._apply_at(url, "o", "r", "abc", creds)
            end
          result.next[None]({(value: GeneratedReleaseNotesOrError) =>
            match value
            | let item: GeneratedReleaseNotes
              if (status == 200) and not malformed
            =>
              h.assert_eq[String]("v1", item.name)
              h.assert_eq[String]("## Changes\n\n* One\n", item.body)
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
