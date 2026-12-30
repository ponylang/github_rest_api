use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _GitCommitObjectTests
  fun data(): JSONObject =>
    let author = JSONObject.update("name", "Pat")
      .update("email", "pat@example.org")
      .update("date", "2026-01-01T00:00:00Z")
    let committer = JSONObject.update("name", "Lee")
      .update("email", "lee@example.org")
      .update("date", "2026-01-02T00:00:00Z")
    let parents = JSONArray.push(JSONObject.update("sha", "z"))
      .push(JSONObject.update("sha", "a"))
    JSONObject.update("sha", "commit-sha")
      .update("url", "commit-url")
      .update("node_id", "node")
      .update("html_url", "web")
      .update("message", "Merge\n\nDetails")
      .update("author", author)
      .update("committer", committer)
      .update("tree", JSONObject.update("sha", "tree-sha"))
      .update("parents", parents)

  fun tests(test: PonyTest) =>
    test(_TestGitCommitObjectFields)
    test(_TestGitCommitObjectResponse("53202", false, 200))
    test(_TestGitCommitObjectResponse("53203", true, 200))
    test(_TestGitCommitObjectResponse("53204", false, 404))
    test(_TestGitCommitObjectResponse("53205", true, 409))
    test(_TestGitCommitObjectResponse("53206", false, 200, true))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "git-commit/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        GetGitCommit._apply_at("https://example.invalid", "", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "git-commit/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        GetGitCommit._apply_at(
          "https://example.invalid", "o", "..", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "git-commit/empty",
      "Commit SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        GetGitCommit._apply_at("https://example.invalid", "o", "r", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "git-commit/dot",
      "Commit SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        GetGitCommit._apply_at("https://example.invalid", "o", "r", ".", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "git-commit/dotdot",
      "Commit SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        GetGitCommit._apply_at("https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "git-commit/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .get_git_commit("abc")
        else
          Promise[GitCommitObjectOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "git-commit/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .get_git_commit("abc")
        else
          Promise[GitCommitObjectOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[GitCommitObject](
      "git-commit/template",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        GetGitCommit._apply_at("https://bad{", "o", "r", "abc", creds)
      } val))

class \nodoc\ iso _TestGitCommitObjectFields is UnitTest
  fun name(): String => "git-commit/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _GitCommitObjectTests.data()
    let item = GitCommitObjectJSONConverter(JSONNav(data), creds)?
    h.assert_eq[String]("commit-sha", item.sha)
    h.assert_eq[String]("commit-url", item.url)
    h.assert_eq[String]("node", item.node_id)
    h.assert_eq[String]("web", item.html_url)
    h.assert_eq[String]("Merge\n\nDetails", item.message)
    h.assert_eq[String]("Pat", item.author.name)
    h.assert_eq[String]("pat@example.org", item.author.email)
    h.assert_eq[String]("2026-01-01T00:00:00Z", item.author_date)
    h.assert_eq[String]("Lee", item.committer.name)
    h.assert_eq[String]("lee@example.org", item.committer.email)
    h.assert_eq[String]("2026-01-02T00:00:00Z", item.committer_date)
    h.assert_eq[String]("tree-sha", item.tree_sha)
    h.assert_eq[USize](2, item.parent_shas.size())
    h.assert_eq[String]("z", item.parent_shas(0)?)
    h.assert_eq[String]("a", item.parent_shas(1)?)

    let root = data.update("parents", JSONArray)
    let result = GitCommitObjectJSONConverter(JSONNav(root), creds)?
    h.assert_eq[USize](0, result.parent_shas.size())

    let one = JSONArray.push(JSONObject.update("sha", "b"))
    let single =
      GitCommitObjectJSONConverter(
        JSONNav(data.update("parents", one)), creds)?
    h.assert_array_eq[String](["b"], single.parent_shas)

    let three = one.push(JSONObject.update("sha", "c"))
      .push(JSONObject.update("sha", "a"))
    let merge =
      GitCommitObjectJSONConverter(
        JSONNav(data.update("parents", three)), creds)?
    h.assert_array_eq[String](["b"; "c"; "a"], merge.parent_shas)

    for key in
      [ "sha"; "url"; "node_id"; "html_url"; "message"; "author"
        "committer"; "tree"; "parents" ].values()
    do
      _reject(h, creds, data.remove(key))
      _reject(h, creds, data.update(key, false))
      _reject(h, creds, data.update(key, None))
    end
    for key in ["author"; "committer"].values() do
      let person = JSONNav(data)(key).as_object()?
      for field in ["name"; "email"; "date"].values() do
        _reject(h, creds, data.update(key, person.remove(field)))
      end
    end
    _reject(h, creds, data.update("tree", JSONObject))
    let bad = JSONArray.push(JSONObject.update("sha", "first"))
      .push(JSONObject.update("sha", false))
    _reject(h, creds, data.update("parents", bad))

  fun _reject(h: TestHelper, creds: req.Credentials, data: JSONObject) =>
    try
      GitCommitObjectJSONConverter(JSONNav(data), creds)?
      h.fail("accepted invalid commit " + data.print())
    end

class \nodoc\ iso _TestGitCommitObjectResponse is UnitTest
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
    "git-commit/" + (if _oo then "oo/" else "get/" end) +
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
    let data = _GitCommitObjectTests.data()
    let body: String val =
      if status != 200 then
        "oops"
      elseif malformed then
        data.remove("parents").print()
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
            if oo then repo.get_git_commit("abc")
            else GetGitCommit._apply_at(url, "o", "r", "abc", creds)
            end
          result.next[None]({(value: GitCommitObjectOrError) =>
            match value
            | let item: GitCommitObject if (status == 200) and not malformed =>
              h.assert_eq[String]("commit-sha", item.sha)
              h.assert_eq[String]("tree-sha", item.tree_sha)
              h.assert_eq[USize](2, item.parent_shas.size())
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
