use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _GitTreeTests
  fun entry(): JSONObject =>
    JSONObject.update("path", "docs/index.md")
      .update("mode", "100644")
      .update("type", "blob")
      .update("sha", "file-sha")
      .update("size", I64(0))
      .update("url", "file-url")

  fun data(): JSONObject =>
    let directory =
      JSONObject.update("path", "docs")
        .update("mode", "040000")
        .update("type", "tree")
        .update("sha", "dir-sha")
        .update("url", "dir-url")
    let submodule =
      JSONObject.update("path", "vendor")
        .update("mode", "160000")
        .update("type", "commit")
        .update("sha", "module-sha")
    JSONObject.update("sha", "root-sha")
      .update("url", "root-url")
      .update("truncated", true)
      .update("tree", JSONArray.push(directory).push(entry()).push(submodule))

  fun tests(test: PonyTest) =>
    test(_TestGitTreeFields)
    test(_TestGitTreeInvalid)
    test(_TestGitTreeResponse("50204", false, 200))
    test(_TestGitTreeResponse("50205", true, 200))
    test(_TestGitTreeResponse("50206", false, 404))
    test(_TestGitTreeResponse("50207", true, 200, true))
    test(_TestInvalidPathSegmentError[GitTree](
      "git-tree/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at("https://example.invalid", "", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "git-tree/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at("https://example.invalid", "o", "..", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "git-tree/empty",
      "Tree reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at("https://example.invalid", "o", "r", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "git-tree/dot",
      "Tree reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at("https://example.invalid", "o", "r", ".", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "git-tree/dotdot",
      "Tree reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at("https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "git-tree/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .get_git_tree("abc")
        else
          Promise[GitTreeOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "git-tree/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .get_git_tree("abc")
        else
          Promise[GitTreeOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[GitTree](
      "git-tree/template",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at("https://bad{", "o", "r", "abc", creds)
      } val))

class \nodoc\ iso _TestGitTreeFields is UnitTest
  fun name(): String => "git-tree/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _GitTreeTests.data()
    let tree = GitTreeJSONConverter(JSONNav(data), creds)?
    h.assert_eq[String]("root-sha", tree.sha)
    h.assert_eq[String]("root-url", tree.url as String)
    h.assert_true(tree.truncated)
    h.assert_eq[USize](3, tree.entries.size())
    let directory = tree.entries(0)?
    h.assert_eq[String]("040000", directory.mode)
    h.assert_eq[String]("tree", directory.kind)
    h.assert_eq[String]("dir-sha", directory.sha)
    h.assert_true(directory.size is None)
    h.assert_eq[String]("dir-url", directory.url as String)
    let file = tree.entries(1)?
    h.assert_eq[String]("docs/index.md", file.path)
    h.assert_eq[String]("file-sha", file.sha)
    h.assert_eq[String]("blob", file.kind)
    h.assert_eq[I64](0, file.size as I64)
    h.assert_eq[String]("file-url", file.url as String)
    let submodule = tree.entries(2)?
    h.assert_eq[String]("commit", submodule.kind)
    h.assert_true(submodule.size is None)
    h.assert_true(submodule.url is None)

    let link =
      _GitTreeTests.entry()
        .update("mode", "120000")
        .update("size", I64(34))
    let other =
      _GitTreeTests.entry()
        .update("path", "a")
        .update("type", "future")
        .update("size", None)
        .update("url", None)
    let entries = JSONArray.push(link).push(other)
    let listing = data.update("tree", entries).update("truncated", false)
    let result = GitTreeJSONConverter(JSONNav(listing), creds)?
    h.assert_false(result.truncated)
    h.assert_eq[String]("docs/index.md", result.entries(0)?.path)
    h.assert_eq[String]("a", result.entries(1)?.path)
    h.assert_eq[String]("120000", result.entries(0)?.mode)
    h.assert_eq[I64](34, result.entries(0)?.size as I64)
    h.assert_eq[String]("future", result.entries(1)?.kind)
    h.assert_true(result.entries(1)?.size is None)
    h.assert_true(result.entries(1)?.url is None)

    let missing = GitTreeJSONConverter(JSONNav(data.remove("url")), creds)?
    h.assert_true(missing.url is None)
    let null_url = JSONNav(data.update("url", None))
    h.assert_true(GitTreeJSONConverter(null_url, creds)?.url is None)

    let empty = data.update("tree", JSONArray).update("truncated", false)
    let complete = GitTreeJSONConverter(JSONNav(empty), creds)?
    h.assert_false(complete.truncated)
    h.assert_eq[USize](0, complete.entries.size())

class \nodoc\ iso _TestGitTreeInvalid is UnitTest
  fun name(): String => "git-tree/invalid"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    let data = _GitTreeTests.data()
    _reject(h, creds, data.update("url", false))
    for key in ["sha"; "tree"; "truncated"].values() do
      _reject(h, creds, data.remove(key))
      _reject(h, creds, data.update(key, I64(0)))
    end
    let entry = _GitTreeTests.entry()
    for key in ["path"; "mode"; "type"; "sha"].values() do
      _reject(h, creds, data.update("tree", JSONArray.push(entry.remove(key))))
    end
    for key in ["path"; "mode"; "type"; "sha"; "size"; "url"].values() do
      let bad = JSONArray.push(entry).push(entry.update(key, false))
      _reject(h, creds, data.update("tree", bad))
    end
    _reject(h, creds, data.update("tree", JSONArray.push(None)))

  fun _reject(h: TestHelper, creds: req.Credentials, data: JSONObject) =>
    try
      GitTreeJSONConverter(JSONNav(data), creds)?
      h.fail("accepted invalid tree " + data.print())
    end

class \nodoc\ iso _TestGitTreeResponse is UnitTest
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
    "git-tree/" + (if _oo then "oo/" else "get/" end) +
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
    let data = _GitTreeTests.data()
    let body: String val =
      if status != 200 then
        "oops"
      elseif malformed then
        data.remove("truncated").print()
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
            if oo then repo.get_git_tree("abc")
            else GetGitTree._apply_at(url, "o", "r", "abc", creds)
            end
          result.next[None]({(value: GitTreeOrError) =>
            match value
            | let item: GitTree if (status == 200) and not malformed =>
              h.assert_eq[String]("root-sha", item.sha)
              h.assert_true(item.truncated)
              h.assert_eq[USize](3, item.entries.size())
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
