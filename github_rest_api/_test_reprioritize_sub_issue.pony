use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ReprioritizeSubIssueTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[Issue](
      "reprioritize-sub-issue/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        ReprioritizeSubIssue._apply_at(
          "https://example.invalid", ".", "r", 1, 7, BeforeSubIssue(8), creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "reprioritize-sub-issue/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        ReprioritizeSubIssue._apply_at(
          "https://example.invalid", "o", "..", 1, 7, BeforeSubIssue(8), creds)
      } val))
    test(_TestInvalidWriteTemplate[Issue](
      "reprioritize-sub-issue/template",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        ReprioritizeSubIssue._apply_at(
          "https://bad{", "o", "r", 1, 7, BeforeSubIssue(8), creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "reprioritize-sub-issue/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid?q", creds)?
            .reprioritize_sub_issue(7, BeforeSubIssue(8))
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "reprioritize-sub-issue/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid#f", creds)?
            .reprioritize_sub_issue(7, AfterSubIssue(8))
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestReprioritizeSubIssue("53802", "before", 200))
    test(_TestReprioritizeSubIssue("53803", "before-oo", 200))
    test(_TestReprioritizeSubIssue("53804", "after", 200))
    test(_TestReprioritizeSubIssue("53805", "after-oo", 200))
    test(_TestReprioritizeSubIssue("53806", "before", 201))
    test(_TestReprioritizeSubIssue("53807", "after", 422))
    test(_TestReprioritizeSubIssue("53808", "after-oo", 200, true))

class \nodoc\ iso _TestReprioritizeSubIssue is UnitTest
  let _port: String
  let _scenario: String
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    scenario: String,
    status: U16,
    malformed: Bool = false)
  =>
    _port = port
    _scenario = scenario
    _status = status
    _malformed = malformed

  fun name(): String =>
    "reprioritize-sub-issue/" + _scenario + "/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_issue")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let issue = _IssueAssigneeTests.issue(url + "/repos/o/r", creds)?
    let scenario = _scenario
    let status = _status
    let malformed = _malformed
    let line = "PATCH /repos/o/r/issues/42/sub_issues/priority HTTP/1.1\r\n"
    let expected: String val =
      if scenario.at("before") then
        """{"sub_issue_id":6000000001,"before_id":7000000002}"""
      else
        """{"sub_issue_id":6000000001,"after_id":7000000002}"""
      end
    let data = _IssueWriteResponse.json(url, "closed")
    let body: String val =
      if malformed then data.remove("id").print() else data.print() end
    let responder: _Responder =
      {(request: String): String =>
        if request.at(line) and
          request.contains("\r\nauthorization: Bearer ghp_issue\r\n") and
          _TestWriteBodyMatches(request, expected)
        then
          "HTTP/1.1 " + status.string() + " Test\r\nContent-Length: " +
            body.size().string() + "\r\n\r\n" + body
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, issue, body, status, malformed, scenario, url, creds) =>
          let child: I64 = 6000000001
          let sibling: I64 = 7000000002
          let pending =
            match scenario
            | "before" =>
              ReprioritizeSubIssue._apply_at(
                url, "o", "r", 42, child, BeforeSubIssue(sibling), creds)
            | "before-oo" =>
              issue.reprioritize_sub_issue(child, BeforeSubIssue(sibling))
            | "after" =>
              ReprioritizeSubIssue._apply_at(
                url, "o", "r", 42, child, AfterSubIssue(sibling), creds)
            | "after-oo" =>
              issue.reprioritize_sub_issue(child, AfterSubIssue(sibling))
            else
              h.fail("unknown position scenario " + scenario)
              h.complete(false)
              return
            end
          pending.next[None]({(result: IssueOrError) =>
            let success = status == 200
            match result
            | let updated: Issue if success and not malformed =>
              h.assert_eq[String]("server closed", updated.title)
              h.assert_eq[I64](7358712786, updated.id)
              h.assert_eq[I64](42, updated.number)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if not success =>
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
