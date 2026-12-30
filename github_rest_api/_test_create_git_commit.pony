use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CreateGitCommitTests
  fun tests(test: PonyTest) =>
    test(_TestCreateGitCommit("53510", 201, "merge"))
    test(_TestCreateGitCommit("53511", 201, "merge-oo" where oo = true))
    test(_TestCreateGitCommit("53512", 201, "single" where redirect = true))
    test(_TestCreateGitCommit("53513", 201, "root" where oo = true))
    test(_TestCreateGitCommit("53514", 200, "wrong-status"))
    test(_TestCreateGitCommit("53515", 409, "conflict"))
    test(_TestCreateGitCommit("53516", 422, "empty" where oo = true))
    test(_TestCreateGitCommit("53517", 201, "malformed" where malformed = true))
    test(_TestCreateGitCommit("53518", 201, "author"))
    test(_TestCreateGitCommit("53519", 201, "committer" where oo = true))
    test(_TestCreateGitCommit("53520", 201, "signature"))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "create-git-commit/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        CreateGitCommit._apply_at(
          "https://example.invalid", ".", "r", "m", "t", [], creds)
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "create-git-commit/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        CreateGitCommit._apply_at(
          "https://example.invalid", "o", "..", "m", "t", [], creds)
      } val))
    test(_TestInvalidWriteTemplate[GitCommitObject](
      "create-git-commit/template",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        CreateGitCommit._apply_at("https://bad{", "o", "r", "m", "t", [], creds)
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "create-git-commit/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .create_git_commit("m", "t", [])
        else
          Promise[GitCommitObjectOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitCommitObject](
      "create-git-commit/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitCommitObjectOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .create_git_commit("m", "t", [])
        else
          Promise[GitCommitObjectOrError] .> apply(req.ConversionFailed)
        end
      } val))

  fun expected(scenario: String): String =>
    match scenario
    | "merge" | "merge-oo" =>
      """
      {"message":"fix \"it\"\n","tree":"t","parents":["z","a","c"],
       "author":{"name":"Pat","email":"p@example.org",
         "date":"2025-01-01T00:00:00Z"},
       "committer":{"name":"Lee","email":"l@example.org",
         "date":"2026-01-01T00:00:00Z"},
       "signature":"line1\nline2"}
      """
    | "root" => """{"message":"m","tree":"t","parents":[]}"""
    | "author" =>
      """
      {"message":"m","tree":"t","parents":["p"],
       "author":{"name":"Pat","email":"p@example.org"}}
      """
    | "committer" =>
      """
      {"message":"m","tree":"t","parents":["p"],
       "committer":{"name":"Lee","email":"l@example.org"}}
      """
    | "signature" =>
      """{"message":"m","tree":"t","parents":["p"],"signature":"sig"}"""
    | "empty" =>
      """
      {"message":"","tree":"","parents":[""],
       "author":{"name":"","email":"","date":""},"signature":""}
      """
    else
      """{"message":"m","tree":"t","parents":["p"]}"""
    end

class \nodoc\ iso _TestCreateGitCommit is UnitTest
  let _port: String
  let _status: U16
  let _scenario: String
  let _oo: Bool
  let _redirect: Bool
  let _malformed: Bool

  new iso create(
    port: String,
    status: U16,
    scenario: String,
    oo: Bool = false,
    redirect: Bool = false,
    malformed: Bool = false)
  =>
    _port = port
    _status = status
    _scenario = scenario
    _oo = oo
    _redirect = redirect
    _malformed = malformed

  fun name(): String => "create-git-commit/" + _scenario

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_user")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let status = _status
    let oo = _oo
    let scenario = _scenario
    let merge = (scenario == "merge") or (scenario == "merge-oo")
    let empty = scenario == "empty"
    let message =
      if merge then "fix \"it\"\n"
      elseif empty then ""
      else "m"
      end
    let tree = if empty then "" else "t" end
    let parents: Array[String] val =
      if merge then ["z"; "a"; "c"]
      elseif scenario == "root" then []
      elseif empty then [""]
      else ["p"]
      end
    let author =
      if merge then
        GitCommitIdentity("Pat", "p@example.org", "2025-01-01T00:00:00Z")
      elseif scenario == "author" then GitCommitIdentity("Pat", "p@example.org")
      elseif empty then GitCommitIdentity("", "", "")
      end
    let committer =
      if merge then
        GitCommitIdentity("Lee", "l@example.org", "2026-01-01T00:00:00Z")
      elseif scenario == "committer" then
        GitCommitIdentity("Lee", "l@example.org")
      end
    let signature =
      if merge then "line1\nline2"
      elseif scenario == "signature" then "sig"
      elseif empty then ""
      end
    let expected_body = _CreateGitCommitTests.expected(scenario)
    let redirect = _redirect
    let malformed = _malformed
    let path = if oo then "/mock/git/commits" else "/repos/o/r/git/commits" end
    let body: String val =
      if malformed then "{}"
      elseif status >= 400 then "oops"
      else _GitCommitObjectTests.data().print()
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
            if scenario == "root" then
              repo.create_git_commit(message, tree, parents)
            elseif scenario == "single" then
              CreateGitCommit._apply_at(
                url, "o", "r", message, tree, parents, creds)
            elseif oo then
              repo.create_git_commit(
                message, tree, parents, author, committer, signature)
            else
              CreateGitCommit._apply_at(
                url,
                "o",
                "r",
                message,
                tree,
                parents,
                creds,
                author,
                committer,
                signature)
            end
          result.next[None]({(value: GitCommitObjectOrError) =>
            match value
            | let item: GitCommitObject if (status == 201) and not malformed =>
              h.assert_eq[String]("commit-sha", item.sha)
              h.assert_eq[String]("tree-sha", item.tree_sha)
              h.assert_array_eq[String](["z"; "a"], item.parent_shas)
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
