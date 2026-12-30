use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CreateGitTreeTests
  fun tests(test: PonyTest) =>
    test(_TestCreateGitTree("53410", 201))
    test(_TestCreateGitTree("53411", 201 where oo = true))
    test(_TestCreateGitTree("53412", 201 where redirect = true))
    test(_TestCreateGitTree("53413", 200))
    test(_TestCreateGitTree("53414", 409 where empty = true, base = None))
    test(_TestCreateGitTree(
      "53415", 422 where oo = true, empty = true, base = None))
    test(_TestCreateGitTree("53416", 201 where malformed = true))
    test(_TestCreateGitTree("53417", 201 where base = None))
    test(_TestCreateGitTree("53418", 422 where empty = true, base = ""))
    test(_TestInvalidPathSegmentError[GitTree](
      "create-git-tree/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        CreateGitTree._apply_at("https://example.invalid", ".", "r", [], creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "create-git-tree/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        CreateGitTree._apply_at("https://example.invalid", "o", "..", [], creds)
      } val))
    test(_TestInvalidWriteTemplate[GitTree](
      "create-git-tree/template",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        CreateGitTree._apply_at("https://bad{", "o", "r", [], creds)
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "create-git-tree/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .create_git_tree([])
        else
          Promise[GitTreeOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitTree](
      "create-git-tree/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitTreeOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .create_git_tree([])
        else
          Promise[GitTreeOrError] .> apply(req.ConversionFailed)
        end
      } val))

  fun changes(): Array[GitTreeChange] val =>
    [ GitTreeContent("z/empty", "")
      GitTreeContent("run", "say \"hi\"\n", GitExecutable)
      GitTreeContent("link", "run", GitSymlink)
      GitTreeObject("a.bin", "blob")
      GitTreeObject("bin", "executable", GitExecutable)
      GitTreeObject("lib", "tree", GitDirectory)
      GitTreeObject("vendor", "commit", GitSubmodule)
      GitTreeDelete("obsolete")
      GitTreeDelete("old-link", GitSymlink) ]

  fun expected(): String =>
    """
    {"tree":[
      {"path":"z/empty","mode":"100644","type":"blob","content":""},
      {"path":"run","mode":"100755","type":"blob","content":"say \"hi\"\n"},
      {"path":"link","mode":"120000","type":"blob","content":"run"},
      {"path":"a.bin","mode":"100644","type":"blob","sha":"blob"},
      {"path":"bin","mode":"100755","type":"blob","sha":"executable"},
      {"path":"lib","mode":"040000","type":"tree","sha":"tree"},
      {"path":"vendor","mode":"160000","type":"commit","sha":"commit"},
      {"path":"obsolete","mode":"100644","type":"blob","sha":null},
      {"path":"old-link","mode":"120000","type":"blob","sha":null}
    ],"base_tree":"base"}
    """

class \nodoc\ iso _TestCreateGitTree is UnitTest
  let _port: String
  let _status: U16
  let _oo: Bool
  let _base: (String | None)
  let _empty: Bool
  let _redirect: Bool
  let _malformed: Bool

  new iso create(
    port: String,
    status: U16,
    oo: Bool = false,
    base: (String | None) = "base",
    empty: Bool = false,
    redirect: Bool = false,
    malformed: Bool = false)
  =>
    _port = port
    _status = status
    _oo = oo
    _base = base
    _empty = empty
    _redirect = redirect
    _malformed = malformed

  fun name(): String =>
    "create-git-tree/" + _status.string() +
      if _oo then "/oo"
      elseif (_base is None) and not _empty then "/standalone"
      elseif _redirect then "/redirect"
      elseif _malformed then "/malformed"
      else ""
      end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_user")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let status = _status
    let oo = _oo
    let base = _base
    let changes: Array[GitTreeChange] val =
      if _empty then []
      elseif base is None then
        [ GitTreeContent("hello.txt", "Hello, Pony!")
          GitTreeContent("docs/index.md", "# Welcome") ]
      else _CreateGitTreeTests.changes()
      end
    let expected_body =
      if _empty and (base is None) then """{"tree":[]}"""
      elseif _empty then """{"tree":[],"base_tree":""}"""
      elseif base is None then
        """
        {"tree":[
          {"path":"hello.txt","mode":"100644","type":"blob",
           "content":"Hello, Pony!"},
          {"path":"docs/index.md","mode":"100644","type":"blob",
           "content":"# Welcome"}
        ]}
        """
      else _CreateGitTreeTests.expected()
      end
    let redirect = _redirect
    let malformed = _malformed
    let path = if oo then "/mock/git/trees" else "/repos/o/r/git/trees" end
    let body: String val =
      if malformed then "{}"
      elseif status >= 400 then "oops"
      else _GitTreeTests.data().print()
      end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        h.assert_true(_TestWriteBodyMatches(request, expected_body))
        if redirect then
          if request.at("POST " + path + " HTTP/1.1\r\n") then
            return _TestRedirectResponse("307 Temporary Redirect", "/mid")
          elseif request.at("POST /mid HTTP/1.1\r\n") then
            return _TestRedirectResponse("308 Permanent Redirect", "/done")
          end
          h.assert_true(request.at("POST /done HTTP/1.1\r\n"))
        else
          h.assert_true(request.at("POST " + path + " HTTP/1.1\r\n"))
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
            if oo then
              repo.create_git_tree(changes, base)
            else
              CreateGitTree._apply_at(url, "o", "r", changes, creds, base)
            end
          result.next[None]({(value: GitTreeOrError) =>
            match value
            | let item: GitTree if (status == 201) and not malformed =>
              h.assert_eq[String]("root-sha", item.sha)
              h.assert_true(item.truncated)
              h.assert_eq[USize](3, item.entries.size())
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if status != 201 =>
              let expected = req.UnexpectedStatus(status, body)
              _TestAssertRequestError(h, expected, e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
