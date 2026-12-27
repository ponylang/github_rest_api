use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _GitReferenceWriteTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference-write/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        CreateGitReference._apply_at(
          "https://example.invalid", ".", "r", "heads/x", "sha", creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "git-reference-write/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteGitReference._apply_at(
          "https://example.invalid", "o", "", "heads/x", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference-write/empty",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        CreateGitReference._apply_at(
          "https://example.invalid", "o", "r", "", "sha", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference-write/dot",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        UpdateGitReference._apply_at(
          "https://example.invalid", "o", "r", ".", "sha", creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "git-reference-write/dotdot",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteGitReference._apply_at(
          "https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[GitReference](
      "git-reference-write/template",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        UpdateGitReference._apply_at(
          "https://bad{", "o", "r", "heads/x", "sha", creds)
      } val))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference-write/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .create_git_reference("heads/x", "sha")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[GitReference](
      "git-reference-write/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[GitReferenceOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .update_git_reference("heads/x", "sha")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "git-reference-write/delete-query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .delete_git_reference("heads/x")
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestGitReferenceWrite("49412", CreateGitReference, 201))
    test(_TestGitReferenceWrite("49413", CreateGitReference, 200))
    test(_TestGitReferenceWrite("49414", CreateGitReference, 422))
    test(_TestGitReferenceWrite("49415", CreateGitReference, 201, true))
    test(_TestGitReferenceWrite("49416", UpdateGitReference, 200))
    test(_TestGitReferenceWrite("49417", UpdateGitReference, 201))
    test(_TestGitReferenceWrite("49418", UpdateGitReference, 409))
    test(_TestGitReferenceWrite("49419", UpdateGitReference, 200, true))
    test(_TestGitReferenceWrite("49420", DeleteGitReference, 204))
    test(_TestGitReferenceWrite("49421", DeleteGitReference, 200))
    test(_TestGitReferenceWrite("49422", DeleteGitReference, 422))

type _ReferenceWrite is
  (CreateGitReference | UpdateGitReference | DeleteGitReference)

class \nodoc\ iso _TestGitReferenceWrite is UnitTest
  let _port: String
  let _op: _ReferenceWrite
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    op: _ReferenceWrite,
    status: U16,
    malformed: Bool = false)
  =>
    _port = port
    _op = op
    _status = status
    _malformed = malformed

  fun name(): String =>
    let action =
      match \exhaustive\ _op
      | CreateGitReference => "create/"
      | UpdateGitReference => "update/"
      | DeleteGitReference => "delete/"
      end
    "git-reference-write/" + action + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_user")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let op = _op
    let status = _status
    let malformed = _malformed
    let expected: U16 =
      match \exhaustive\ op
      | CreateGitReference => 201
      | UpdateGitReference => 200
      | DeleteGitReference => 204
      end
    let data = _GitReferenceTests.data("heads/main", "commit")
    let body: String val =
      if status >= 400 then "oops"
      elseif malformed then data.remove("object").print()
      else data.print()
      end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        if op is DeleteGitReference then
          h.assert_true(request.at("\r\n\r\n", -4))
        end
        if status == 204 then return "HTTP/1.1 204 No Content\r\n\r\n" end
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
        {()(h, op, status, malformed, body, expected) =>
          let check =
            {(result: (GitReferenceOrError | req.DeletedOrError)) =>
              match result
              | let e: req.UnexpectedStatus if status != expected =>
                let failure = req.UnexpectedStatus(status, body)
                _TestAssertRequestError(h, failure, e)
              | req.ConversionFailed if malformed => None
              | req.Deleted if (status == expected) and (expected == 204) =>
                None
              | let one: GitReference
                if (status == expected) and not malformed
              =>
                h.assert_eq[String]("refs/heads/main", one.reference)
                h.assert_eq[String]("commit", one.object_type)
                h.assert_eq[String]("sha-heads/main", one.object_sha)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("unexpected success")
              end
              h.complete(true)
            } val
          match \exhaustive\ op
          | CreateGitReference =>
            CreateGitReference._apply_at(
              url, "o", "r", "heads/main", "sha-heads/main", creds)
              .next[None]({(r: GitReferenceOrError) => check(r) })
          | UpdateGitReference =>
            UpdateGitReference._apply_at(
              url, "o", "r", "heads/main", "sha-heads/main", creds)
              .next[None]({(r: GitReferenceOrError) => check(r) })
          | DeleteGitReference =>
            DeleteGitReference._apply_at(url, "o", "r", "heads/main", creds)
              .next[None]({(r: req.DeletedOrError) => check(r) })
          end
        } val)
    h.dispose_when_done(listener)
