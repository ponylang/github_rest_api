use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CreateStatusTests
  fun tests(test: PonyTest) =>
    test(_TestCreateStatus("48937", 201))
    test(_TestCreateStatus("48938", 201 where malformed = true))
    test(_TestCreateStatus("48939", 200))
    test(_TestCreateStatus("48940", 422))
    test(_TestInvalidPathSegmentError[CommitStatus](
      "create-commit-status/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CommitStatusOrError] =>
        CreateCommitStatus._apply_at("base", "", "r", "s", StatePending, creds)
      } val))
    test(_TestInvalidPathSegmentError[CommitStatus](
      "create-commit-status/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CommitStatusOrError] =>
        CreateCommitStatus._apply_at("base", "o", ".", "s", StatePending, creds)
      } val))
    test(_TestInvalidPathSegmentError[CommitStatus](
      "create-commit-status/sha",
      "Commit SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CommitStatusOrError] =>
        CreateCommitStatus._apply_at(
          "base", "o", "r", "..", StatePending, creds)
      } val))
    test(_TestInvalidWriteTemplate[CommitStatus](
      "create-commit-status/template",
      {(creds: req.Credentials): Promise[CommitStatusOrError] =>
        CreateCommitStatus._apply_at(
          "https://bad{", "o", "r", "s", StatePending, creds)
      } val))
    test(_TestInvalidWriteTemplate[CommitStatus](
      "create-commit-status/malformed",
      {(creds: req.Credentials): Promise[CommitStatusOrError] =>
        try
          let repo_obj = _CreateStatusTests.repo("https://bad{", creds)?
          repo_obj.create_commit_status("abc", StatePending)
        else
          Promise[CommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[CommitStatus](
      "create-commit-status/missing",
      "Repository statuses_url template does not accept a commit SHA",
      {(creds: req.Credentials): Promise[CommitStatusOrError] =>
        try
          let repo_obj =
            _CreateStatusTests.repo("https://example.invalid/{ref}", creds)?
          repo_obj.create_commit_status("abc", StatePending)
        else
          Promise[CommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[CommitStatus](
      "create-commit-status/empty",
      "Commit SHA cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CommitStatusOrError] =>
        try
          let repo_obj =
            _CreateStatusTests.repo("https://example.invalid/{sha}", creds)?
          repo_obj.create_commit_status("", StatePending)
        else
          Promise[CommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val))

  fun repo(template_url: String, creds: req.Credentials): Repository ? =>
    let data = _TestRepositoryJSON("x").update("statuses_url", template_url)
    RepositoryJSONConverter(JSONNav(data), creds)?

class \nodoc\ iso _TestCreateStatus is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "create-commit-status/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let malformed = _malformed
    let body: String =
      if malformed then "{}"
      elseif status == 422 then "invalid"
      else _CommitStatusTests.data("pending").print()
      end
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 " + status.string() + " Result\r\nContent-Length: " +
          body.size().string() + "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, url, creds, status, malformed, body) =>
          CreateCommitStatus._apply_at(
            url, "o", "r", "abc", StatePending, creds, "build")
            .next[None]({(result: CommitStatusOrError) =>
              match result
              | let v: CommitStatus if (status == 201) and not malformed =>
                h.assert_eq[I64](62561510701, v.id)
                h.assert_eq[String]("pending", v.state)
                h.assert_eq[String]("build", v.context)
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status != 201 =>
                _TestAssertRequestError(
                  h, req.UnexpectedStatus(status, body), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
