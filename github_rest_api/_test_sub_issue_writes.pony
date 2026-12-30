use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _SubIssueWriteTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[Issue](
      "sub-issue-write/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        AddSubIssue._apply_at(
          "https://example.invalid", ".", "r", 1, 7358712786, creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "sub-issue-write/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        RemoveSubIssue._apply_at(
          "https://example.invalid", "o", "..", 1, 7358712786, creds)
      } val))
    test(_TestInvalidWriteTemplate[Issue](
      "sub-issue-write/template",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        AddSubIssue._apply_at(
          "https://bad{", "o", "r", 1, 7358712786, creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "sub-issue-write/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid?q", creds)?
            .add_sub_issue(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "sub-issue-write/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid#f", creds)?
            .remove_sub_issue(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestSubIssueWrite("53604", "add", 201))
    test(_TestSubIssueWrite("53605", "add-oo", 201))
    test(_TestSubIssueWrite("53606", "replace", 201))
    test(_TestSubIssueWrite("53607", "replace-oo", 201))
    test(_TestSubIssueWrite("53608", "remove", 200))
    test(_TestSubIssueWrite("53609", "remove-oo", 200))
    test(_TestSubIssueWrite("53610", "add", 200))
    test(_TestSubIssueWrite("53611", "remove", 201))
    test(_TestSubIssueWrite("53612", "add", 422))
    test(_TestSubIssueWrite("53613", "remove", 404))
    test(_TestSubIssueWrite("53614", "add", 201, true))
    test(_TestSubIssueWrite("53615", "remove", 200, true))

class \nodoc\ iso _TestSubIssueWrite is UnitTest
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
    "sub-issue-write/" + _scenario + "/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_issue")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let issue = _IssueAssigneeTests.issue(url + "/repos/o/r", creds)?
    let scenario = _scenario
    let add = not scenario.at("remove")
    let status = _status
    let malformed = _malformed
    let line: String val =
      if add then "POST /repos/o/r/issues/42/sub_issues HTTP/1.1\r\n"
      else "DELETE /repos/o/r/issues/42/sub_issue HTTP/1.1\r\n"
      end
    let expected: String val =
      if not add then
        """{"sub_issue_id":6000000001}"""
      elseif scenario.at("replace") then
        """{"sub_issue_id":6000000001,"replace_parent":true}"""
      else
        """{"sub_issue_id":6000000001,"replace_parent":false}"""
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
        {()(h, issue, body, add, status, malformed, scenario, url, creds) =>
          let child: I64 = 6000000001
          let pending =
            match scenario
            | "add" => AddSubIssue._apply_at(url, "o", "r", 42, child, creds)
            | "add-oo" => issue.add_sub_issue(child)
            | "replace" =>
              AddSubIssue._apply_at(url, "o", "r", 42, child, creds, true)
            | "replace-oo" => issue.add_sub_issue(child, true)
            | "remove" =>
              RemoveSubIssue._apply_at(url, "o", "r", 42, child, creds)
            | "remove-oo" => issue.remove_sub_issue(child)
            else
              h.fail("unknown sub-issue scenario " + scenario)
              h.complete(false)
              return
            end
          pending.next[None]({(result: IssueOrError) =>
            let success = status == (if add then U16(201) else U16(200) end)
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
