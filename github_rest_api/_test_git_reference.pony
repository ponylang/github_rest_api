use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _GitReferenceTests
  fun data(name: String, kind: String): JSONObject =>
    let target =
      JSONObject.update("type", kind)
        .update("sha", "sha-" + name)
        .update("url", "target-" + name)
    JSONObject.update("ref", "refs/" + name)
      .update("node_id", "id-" + name)
      .update("url", "ref-" + name)
      .update("object", target)

  fun tests(test: PonyTest) =>
    test(_TestGitReferenceFields)
    test(_TestReferenceResponse("49305", false, 200))
    test(_TestReferenceResponse("49306", true, 200))
    test(_TestReferenceResponse("49307", false, 404))
    test(_TestReferenceResponse("49308", true, 409))
    test(_TestReferenceResponse("49309", false, 200, true))
    test(_TestReferenceResponse("49310", true, 200, true))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        GetGitReference._apply_at(
          "https://example.invalid", "", "r", "heads/main", creds)
      } val))
    test(_TestInvalidPathSegmentError[Array[GitReference] val](
      "git-reference/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitReferencesOrError] =>
        GetMatchingGitReferences._apply_at(
          "https://example.invalid", "o", "..", "heads/", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference/empty",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        GetGitReference._apply_at(
          "https://example.invalid", "o", "r", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[Array[GitReference] val](
      "git-reference/dot",
      "Git reference prefix cannot be \".\" or \"..\"",
      {(creds: req.Credentials): Promise[GitReferencesOrError] =>
        GetMatchingGitReferences._apply_at(
          "https://example.invalid", "o", "r", ".", creds)
      } val))
    test(_TestInvalidPathSegmentError[Array[GitReference] val](
      "git-reference/dot-prefix-parent",
      "Git reference prefix cannot be \".\" or \"..\"",
      {(creds: req.Credentials): Promise[GitReferencesOrError] =>
        GetMatchingGitReferences._apply_at(
          "https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference/dotdot",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        GetGitReference._apply_at(
          "https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .get_git_reference("heads/main")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[Array[GitReference] val](
      "git-reference/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitReferencesOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .get_matching_git_references("heads/main")
        else
          Promise[GitReferencesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[Array[GitReference] val](
      "git-reference/template",
      {(creds: req.Credentials): Promise[GitReferencesOrError] =>
        GetMatchingGitReferences._apply_at(
          "https://bad{", "o", "r", "heads/", creds)
      } val))

class \nodoc\ iso _TestGitReferenceFields is UnitTest
  fun name(): String => "git-reference/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _GitReferenceTests.data("tags/v1", "tag")
    let item = GitReferenceJSONConverter(JSONNav(data), creds)?
    h.assert_eq[String]("refs/tags/v1", item.reference)
    h.assert_eq[String]("id-tags/v1", item.node_id)
    h.assert_eq[String]("ref-tags/v1", item.url)
    h.assert_eq[String]("tag", item.object_type)
    h.assert_eq[String]("sha-tags/v1", item.object_sha)
    h.assert_eq[String]("target-tags/v1", item.object_url)

    let empty = _GitReferencesJSON(JSONNav(JSONArray), creds)?
    h.assert_eq[USize](0, empty.size())
    let other = _GitReferenceTests.data("notes/build", "future")
    let both = JSONArray.push(other).push(data)
    let refs = _GitReferencesJSON(JSONNav(both), creds)?
    h.assert_eq[USize](2, refs.size())
    h.assert_eq[String]("future", refs(0)?.object_type)
    h.assert_eq[String]("refs/tags/v1", refs(1)?.reference)
    try
      _GitReferencesJSON(JSONNav(data), creds)?
      h.fail("expected an array")
    end
    let fields: Array[String] val = ["ref"; "node_id"; "url"; "object"]
    _TestRequiredFields(h, GitReferenceJSONConverter, data, fields)
    for key in fields.values() do
      try
        GitReferenceJSONConverter(JSONNav(data.update(key, false)), creds)?
        h.fail("accepted invalid " + key)
      end
    end
    let target = JSONNav(data)("object").as_object()?
    for field in ["type"; "sha"; "url"].values() do
      let cases = [target.remove(field); target.update(field, false)]
      for invalid in cases.values() do
        let bad = data.update("object", invalid)
        try
          GitReferenceJSONConverter(JSONNav(bad), creds)?
          h.fail("accepted invalid " + field)
        end
      end
    end

class \nodoc\ iso _TestReferenceResponse is UnitTest
  let _port: String
  let _many: Bool
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    many: Bool,
    status: U16,
    malformed: Bool = false)
  =>
    _port = port
    _many = many
    _status = status
    _malformed = malformed

  fun name(): String =>
    "git-reference/" + (if _many then "list/" else "get/" end) +
      _status.string() + if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let many = _many
    let status = _status
    let malformed = _malformed
    let data = _GitReferenceTests.data("heads/main", "commit")
    let body: String val =
      if status != 200 then
        "oops"
      elseif many then
        let list = JSONArray.push(data)
        if malformed then list.push(None).print() else list.print() end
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
        {()(h, many, status, malformed) =>
          let check =
            {(result: (GitReferenceOrError | GitReferencesOrError)) =>
              match result
              | let one: GitReference if (status == 200) and not malformed =>
                h.assert_eq[String]("commit", one.object_type)
                h.assert_eq[String]("sha-heads/main", one.object_sha)
              | let refs: Array[GitReference] val
                if (status == 200) and not malformed
              =>
                h.assert_eq[USize](1, refs.size())
                try
                  h.assert_eq[String]("refs/heads/main", refs(0)?.reference)
                else
                  h.fail("missing reference")
                end
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status != 200 =>
                let expected = req.UnexpectedStatus(status, "oops")
                _TestAssertRequestError(h, expected, e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            } val
          if many then
            GetMatchingGitReferences._apply_at(url, "o", "r", "heads/", creds)
              .next[None]({(r: GitReferencesOrError) => check(r) })
          else
            GetGitReference._apply_at(url, "o", "r", "heads/main", creds)
              .next[None]({(r: GitReferenceOrError) => check(r) })
          end
        } val)
    h.dispose_when_done(listener)
