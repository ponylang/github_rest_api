use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ParentIssueTests
  fun tests(test: PonyTest) =>
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[Issue](
        "parent-issue/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo): Promise[IssueOrError] =>
          GetParentIssue._apply_at("https://x", owner, repo, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[Issue](
      "parent-issue/template",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        GetParentIssue._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[Issue](
        "parent-issue/" + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[IssueOrError] =>
          try
            _IssueAssigneeTests.issue("https://x" + suffix, creds)?
              .get_parent_issue()
          else
            Promise[IssueOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestParentIssue("52702", 200))
    test(_TestParentIssue("52703", 200 where malformed = true))
    test(_TestParentIssue("52704", 404))
    test(_TestParentIssue("52705", 410))

class \nodoc\ iso _TestParentIssue is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "parent-issue/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_parent")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let base = _TestURL(_TestHost(), _port, "")
    let status = _status
    let malformed = _malformed
    let other: String = base + "/repos/o/other"
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_parent\r\n") then
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("GET /repos/o/other/issues/42/parent HTTP/1.1\r\n") then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\nroot"
        end
        if not request.at("GET /repos/o/r/issues/7/parent HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status != 200 then
          return "HTTP/1.1 " + status.string() +
            " Error\r\nContent-Length: 4\r\n\r\noops"
        end
        if malformed then
          let body = _IssueWriteResponse.json(other, "open")
            .update("labels", JSONArray.push("bug"))
            .print()
          return "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
            "\r\n\r\n" + consume body
        end
        _IssueWriteResponse(other, "200 OK", "open")
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {() =>
          GetParentIssue._apply_at(base, "o", "r", 7, creds)
            .next[None]({(result: IssueOrError) =>
              match result
              | let parent: Issue if (status == 200) and not malformed =>
                h.assert_eq[I64](42, parent.number)
                h.assert_eq[String](other, parent.repository_url)
                parent.get_parent_issue().next[None](_TestParentRoot~apply(h))
              | req.ConversionFailed if malformed => h.complete(true)
              | let e: req.UnexpectedStatus if status != 200 =>
                let expected = req.UnexpectedStatus(status, "oops")
                _TestAssertRequestError(h, expected, e)
                h.complete(true)
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              else
                h.fail("Expected a request error")
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TestParentRoot
  fun apply(h: TestHelper, result: IssueOrError) =>
    match result
    | let e: req.RequestError =>
      _TestAssertRequestError(h, req.UnexpectedStatus(404, "root"), e)
    else h.fail("Expected a 404 for the parent of the root issue")
    end
    h.complete(true)
