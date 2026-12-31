use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _IssueBlockerWriteTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[Issue](
      "issue-blocker-write/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueBlocker._apply_at(
          "https://example.invalid", ".", "r", 1, 7358712786, creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "issue-blocker-write/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        RemoveIssueBlocker._apply_at(
          "https://example.invalid", "o", "..", 1, 7358712786, creds)
      } val))
    test(_TestInvalidWriteTemplate[Issue](
      "issue-blocker-write/template",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueBlocker._apply_at(
          "https://bad{", "o", "r", 1, 7358712786, creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "issue-blocker-write/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid?q", creds)?
            .add_blocker(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "issue-blocker-write/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid#f", creds)?
            .remove_blocker(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestIssueBlockerWrite("53704", "add", 201))
    test(_TestIssueBlockerWrite("53705", "add-oo", 201))
    test(_TestIssueBlockerWrite("53706", "add", 301))
    test(_TestIssueBlockerWrite("53707", "remove", 301))
    test(_TestIssueBlockerWrite("53708", "remove", 200))
    test(_TestIssueBlockerWrite("53709", "remove-oo", 200))
    test(_TestIssueBlockerWrite("53710", "add", 200))
    test(_TestIssueBlockerWrite("53711", "remove", 201))
    test(_TestIssueBlockerWrite("53712", "add", 422))
    test(_TestIssueBlockerWrite("53713", "remove", 404))
    test(_TestIssueBlockerWrite("53714", "add", 201, true))
    test(_TestIssueBlockerWrite("53715", "remove", 200, true))

class \nodoc\ iso _TestIssueBlockerWrite is UnitTest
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
    "issue-blocker-write/" + _scenario + "/" + _status.string() +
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
      if add then
        "POST /repos/o/r/issues/42/dependencies/blocked_by HTTP/1.1\r\n"
      else
        "DELETE /repos/o/r/issues/42/dependencies/blocked_by/6000000001" +
          " HTTP/1.1\r\n"
      end
    let location =
      if status == 301 then "Location: /moved\r\n" else "" end
    let data = _IssueWriteResponse.json(url, "closed")
    let body: String val =
      if malformed then data.remove("id").print() else data.print() end
    let responder: _Responder =
      {(request: String): String =>
        let valid_body =
          if add then
            _TestWriteBodyMatches(request, """{"issue_id":6000000001}""")
          else
            request.at("\r\n\r\n", -4)
          end
        if request.at(line) and
          request.contains("\r\nauthorization: Bearer ghp_issue\r\n") and
          valid_body
        then
          "HTTP/1.1 " + status.string() + " Test\r\n" + location +
            "Content-Length: " +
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
          let blocker: I64 = 6000000001
          let pending =
            match scenario
            | "add" =>
              AddIssueBlocker._apply_at(url, "o", "r", 42, blocker, creds)
            | "add-oo" => issue.add_blocker(blocker)
            | "remove" =>
              RemoveIssueBlocker._apply_at(url, "o", "r", 42, blocker, creds)
            | "remove-oo" => issue.remove_blocker(blocker)
            else
              h.fail("unknown issue-blocker scenario " + scenario)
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
