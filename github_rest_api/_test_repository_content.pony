use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryContentTests
  fun data(kind: String): JSONObject =>
    JSONObject.update("name", "a")
      .update("path", "lib/a")
      .update("sha", "abc")
      .update("size", I64(3))
      .update("type", kind)

  fun file(): JSONObject =>
    data("file").update("encoding", "base64").update("content", "YWJj\n")

  fun tests(test: PonyTest) =>
    test(_TestRepositoryContentFields)
    test(_TestRepositoryContentInvalid)
    test(_TestRepositoryContentResponse("49510", false, 200))
    test(_TestRepositoryContentResponse("49511", true, 200))
    test(_TestRepositoryContentResponse("49512", false, 404))
    test(_TestRepositoryContentResponse("49513", true, 201))
    test(_TestRepositoryContentResponse("49514", true, 200, true))
    test(_TestRepositoryContentResponse("49515", false, 200, true))
    test(_TestInvalidPathSegmentError[RepositoryContent](
      "repository-content/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[RepositoryContentOrError] =>
        GetRepositoryContent._apply_at(
          "https://example.invalid", ".", "r", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[RepositoryFile](
      "repository-content/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[RepositoryFileOrError] =>
        GetRepositoryReadme._apply_at(
          "https://example.invalid", "o", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[RepositoryContent](
      "repository-content/content-ref",
      "Git reference cannot be empty",
      {(creds: req.Credentials): Promise[RepositoryContentOrError] =>
        GetRepositoryContent._apply_at(
          "https://example.invalid", "o", "r", "a", creds, "")
      } val))
    test(_TestInvalidPathSegmentError[RepositoryFile](
      "repository-content/readme-ref",
      "Git reference cannot be empty",
      {(creds: req.Credentials): Promise[RepositoryFileOrError] =>
        GetRepositoryReadme._apply_at(
          "https://example.invalid", "o", "r", creds, "")
      } val))
    test(_TestInvalidPathSegmentError[RepositoryContent](
      "repository-content/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[RepositoryContentOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .get_content("a")
        else
          Promise[RepositoryContentOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[RepositoryFile](
      "repository-content/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[RepositoryFileOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .get_readme()
        else
          Promise[RepositoryFileOrError] .> apply(req.ConversionFailed)
        end
      } val))
    let paths =
      [
        ("leading", "/a")
        ("trailing", "a/")
        ("doubled", "a//b")
        ("dot", "a/./b")
        ("parent", "a/../b")
      ]
    for (label, path) in paths.values() do
      test(_TestInvalidPathSegmentError[RepositoryContent](
        "repository-content/" + label,
        "Path component cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials): Promise[RepositoryContentOrError] =>
          GetRepositoryContent._apply_at(
            "https://example.invalid", "o", "r", path, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[RepositoryContent](
      "repository-content/template",
      {(creds: req.Credentials): Promise[RepositoryContentOrError] =>
        GetRepositoryContent._apply_at("https://bad{", "o", "r", "a", creds)
      } val))
    test(_TestInvalidWriteTemplate[RepositoryContent](
      "repository-content/template-oo",
      {(creds: req.Credentials): Promise[RepositoryContentOrError] =>
        try
          _WorkflowDispatchTests.repo("https://bad{", creds)?.get_content("a")
        else
          Promise[RepositoryContentOrError] .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ iso _TestRepositoryContentFields is UnitTest
  fun name(): String => "repository-content/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _RepositoryContentTests
    let convert = RepositoryContentJSONConverter
    let file = convert(JSONNav(data.file()), creds)? as RepositoryFile
    h.assert_eq[String]("a", file.name)
    h.assert_eq[String]("lib/a", file.path)
    h.assert_eq[String]("abc", file.sha)
    h.assert_eq[I64](3, file.size)
    h.assert_eq[String]("base64", file.encoding)
    h.assert_eq[String]("YWJj\n", file.content)
    let empty = data.file().update("content", "").update("size", I64(0))
    let empty_file = RepositoryFileJSONConverter(JSONNav(empty), creds)?
    h.assert_eq[String]("", empty_file.content)
    let omitted =
      data.file().update("content", "")
        .update("encoding", "none")
        .update("size", I64(2_000_000))
    let large = convert(JSONNav(omitted), creds)? as RepositoryFile
    h.assert_eq[String]("none", large.encoding)
    h.assert_eq[String]("", large.content)
    h.assert_eq[I64](2_000_000, large.size)
    let link = data.data("symlink").update("target", "../test")
    let symlink = convert(JSONNav(link), creds)? as RepositorySymlink
    h.assert_eq[String]("a", symlink.name)
    h.assert_eq[String]("lib/a", symlink.path)
    h.assert_eq[String]("abc", symlink.sha)
    h.assert_eq[I64](3, symlink.size)
    h.assert_eq[String]("../test", symlink.target)
    let sub = data.data("submodule").update("submodule_git_url", "git-url")
    let sm = convert(JSONNav(sub), creds)? as RepositorySubmodule
    h.assert_eq[String]("a", sm.name)
    h.assert_eq[String]("lib/a", sm.path)
    h.assert_eq[String]("abc", sm.sha)
    h.assert_eq[I64](3, sm.size)
    h.assert_eq[String]("git-url", sm.submodule_git_url)
    let none = convert(JSONNav(JSONArray), creds)?
      as Array[RepositoryDirectoryEntry] val
    h.assert_eq[USize](0, none.size())
    let items = JSONArray.push(data.data("dir")).push(data.data("file"))
    let entries = convert(JSONNav(items), creds)?
      as Array[RepositoryDirectoryEntry] val
    h.assert_eq[USize](2, entries.size())
    h.assert_eq[String]("a", entries(0)?.name)
    h.assert_eq[String]("lib/a", entries(0)?.path)
    h.assert_eq[String]("abc", entries(0)?.sha)
    h.assert_eq[I64](3, entries(0)?.size)
    h.assert_eq[String]("dir", entries(0)?.kind)
    h.assert_eq[String]("file", entries(1)?.kind)

class \nodoc\ iso _TestRepositoryContentInvalid is UnitTest
  fun name(): String => "repository-content/invalid"

  fun ref apply(h: TestHelper) =>
    let data = _RepositoryContentTests
    let creds = _TestDummyCredentials(h)
    let link = data.data("symlink").update("target", "a")
    let sub = data.data("submodule").update("submodule_git_url", "git-url")
    let dir = data.data("dir")
    for obj in [data.file(); link; sub; dir].values() do
      for field in obj.keys() do
        let invalid = [obj.remove(field); obj.update(field, false)]
        for value in invalid.values() do
          try
            if obj is dir then
              RepositoryContentJSONConverter(
                JSONNav(JSONArray.push(value)), creds)?
            else
              RepositoryContentJSONConverter(JSONNav(value), creds)?
            end
            h.fail("accepted invalid " + field)
          end
        end
      end
    end
    try
      RepositoryContentJSONConverter(
        JSONNav(data.file().update("type", "unknown")), creds)?
      h.fail("accepted unknown object type")
    end
    try
      RepositoryFileJSONConverter(
        JSONNav(data.file().update("type", "symlink")), creds)?
      h.fail("accepted the wrong README type")
    end

class \nodoc\ iso _TestRepositoryContentResponse is UnitTest
  let _port: String
  let _readme: Bool
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    readme: Bool,
    status: U16,
    malformed: Bool = false)
  =>
    _port = port
    _readme = readme
    _status = status
    _malformed = malformed

  fun name(): String =>
    "repository-content/" + (if _readme then "readme/" else "path/" end) +
      _status.string() + if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let readme = _readme
    let status = _status
    let malformed = _malformed
    let data = _RepositoryContentTests.file()
    let body: String val =
      if status == 404 then
        "oops"
      elseif readme then
        if malformed then data.remove("encoding").print() else data.print() end
      else
        let list = JSONArray.push(data)
        if malformed then list.push(None).print() else list.print() end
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
        {()(h, readme, status, malformed, body) =>
          let check =
            {(result: RepositoryContentOrError) =>
              match result
              | let e: req.UnexpectedStatus if status != 200 =>
                let expected = req.UnexpectedStatus(status, body)
                _TestAssertRequestError(h, expected, e)
              | req.ConversionFailed if malformed => None
              | let file: RepositoryFile
                if readme and (status == 200) and not malformed
              =>
                h.assert_eq[String]("YWJj\n", file.content)
                h.assert_eq[String]("base64", file.encoding)
              | let entries: Array[RepositoryDirectoryEntry] val
                if (not readme) and (status == 200) and not malformed
              =>
                h.assert_eq[USize](1, entries.size())
                try
                  h.assert_eq[String]("lib/a", entries(0)?.path)
                else
                  h.fail("missing entry")
                end
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("unexpected result")
              end
              h.complete(true)
            } val
          if readme then
            GetRepositoryReadme._apply_at(url, "o", "r", creds)
              .next[None]({(r: RepositoryFileOrError) => check(r) })
          else
            GetRepositoryContent._apply_at(url, "o", "r", "lib", creds)
              .next[None]({(r: RepositoryContentOrError) => check(r) })
          end
        } val)
    h.dispose_when_done(listener)
