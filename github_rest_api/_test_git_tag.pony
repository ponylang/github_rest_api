use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _GitTagTests
  fun data(): JSONObject =>
    JSONObject.update("tag", "v1")
      .update("sha", "tag-sha")
      .update("node_id", "node")
      .update("url", "tag-url")
      .update("message", "release\n")
      .update("tagger", person())
      .update("object", target())
      .update("verification", report())

  fun person(): JSONObject =>
    JSONObject.update("name", "A")
      .update("email", "a@example.com")
      .update("date", "2026-12-01T00:00:00Z")

  fun target(): JSONObject =>
    JSONObject.update("type", "tag")
      .update("sha", "target-sha")
      .update("url", "target-url")

  fun report(): JSONObject =>
    JSONObject.update("verified", true)
      .update("reason", "valid")
      .update("verified_at", "2026-12-02T00:00:00Z")

  fun tests(test: PonyTest) =>
    test(_TestGitTagFields)
    test(_TestGitTagResponse("49902", false, 200))
    test(_TestGitTagResponse("49903", true, 200))
    test(_TestGitTagResponse("49904", false, 404))
    test(_TestGitTagResponse("49905", true, 409))
    test(_TestGitTagResponse("49906", false, 200, true))
    test(_TestInvalidPathSegmentError[GitTag](
      "git-tag/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        GetGitTag._apply_at("https://example.invalid", "", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "git-tag/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        GetGitTag._apply_at("https://example.invalid", "o", "..", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "git-tag/empty",
      "Tag SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        GetGitTag._apply_at("https://example.invalid", "o", "r", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "git-tag/dot",
      "Tag SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        GetGitTag._apply_at("https://example.invalid", "o", "r", ".", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "git-tag/dotdot",
      "Tag SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        GetGitTag._apply_at("https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "git-tag/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .get_git_tag("abc")
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitTag](
      "git-tag/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .get_git_tag("abc")
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[GitTag](
      "git-tag/template",
      {(creds: req.Credentials): Promise[GitTagOrError] =>
        GetGitTag._apply_at("https://bad{", "o", "r", "abc", creds)
      } val))

class \nodoc\ iso _TestGitTagFields is UnitTest
  fun name(): String => "git-tag/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _GitTagTests.data()
    let item = GitTagJSONConverter(JSONNav(data), creds)?
    h.assert_eq[String]("v1", item.name)
    h.assert_eq[String]("node", item.node_id)
    h.assert_eq[String]("tag-url", item.url)
    h.assert_eq[String]("tag-sha", item.sha)
    h.assert_eq[String]("release\n", item.message)
    h.assert_eq[String]("tag", item.object_type)
    h.assert_eq[String]("target-sha", item.object_sha)
    h.assert_eq[String]("target-url", item.object_url)
    h.assert_eq[String]("A", item.tagger.name)
    h.assert_eq[String]("a@example.com", item.tagger.email)
    h.assert_eq[String]("2026-12-01T00:00:00Z", item.tagger_date)
    let report = item.verification as GitTagVerification
    h.assert_true(report.verified)
    h.assert_eq[String]("valid", report.reason)
    h.assert_eq[String]("2026-12-02T00:00:00Z", report.verified_at as String)

    for absent in
      [data.remove("verification"); data.update("verification", None)].values()
    do
      let result = GitTagJSONConverter(JSONNav(absent), creds)?
      h.assert_true(result.verification is None)
    end
    let unsigned =
      JSONObject.update("verified", false).update("reason", "unsigned")
    for value in [unsigned; unsigned.update("verified_at", None)].values() do
      let nav = JSONNav(data.update("verification", value))
      let result = GitTagJSONConverter(nav, creds)?
      let check = result.verification as GitTagVerification
      h.assert_false(check.verified)
      h.assert_eq[String]("unsigned", check.reason)
      h.assert_true(check.verified_at is None)
    end

    for key in
      ["tag"; "sha"; "node_id"; "url"; "message"; "tagger"; "object"].values()
    do
      _reject(h, creds, data.remove(key))
      _reject(h, creds, data.update(key, false))
    end
    for key in ["name"; "email"; "date"].values() do
      let person = _GitTagTests.person().remove(key)
      _reject(h, creds, data.update("tagger", person))
      let bad = _GitTagTests.person().update(key, I64(0))
      _reject(h, creds, data.update("tagger", bad))
    end
    for key in ["type"; "sha"; "url"].values() do
      let target = _GitTagTests.target().remove(key)
      _reject(h, creds, data.update("object", target))
      let bad = _GitTagTests.target().update(key, I64(0))
      _reject(h, creds, data.update("object", bad))
    end
    _reject(h, creds, data.update("verification", false))
    let fields = _GitTagTests.report()
    for key in ["verified"; "reason"].values() do
      _reject(h, creds, data.update("verification", fields.remove(key)))
    end
    for key in ["verified"; "reason"; "verified_at"].values() do
      let bad = fields.update(key, I64(0))
      _reject(h, creds, data.update("verification", bad))
    end

  fun _reject(h: TestHelper, creds: req.Credentials, data: JSONObject) =>
    try
      GitTagJSONConverter(JSONNav(data), creds)?
      h.fail("accepted invalid tag " + data.print())
    end

class \nodoc\ iso _TestGitTagResponse is UnitTest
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
    "git-tag/" + (if _oo then "oo/" else "get/" end) +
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
    let data = _GitTagTests.data()
    let body: String val =
      if status != 200 then
        "oops"
      elseif malformed then
        data.remove("object").print()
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
            if oo then repo.get_git_tag("abc")
            else GetGitTag._apply_at(url, "o", "r", "abc", creds)
            end
          result.next[None]({(value: GitTagOrError) =>
            match value
            | let item: GitTag if (status == 200) and not malformed =>
              h.assert_eq[String]("tag-sha", item.sha)
              h.assert_eq[String]("target-sha", item.object_sha)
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
