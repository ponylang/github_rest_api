use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _IssueLockTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[req.Deleted](
      "issue-lock/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        LockIssue._apply_at("https://example.invalid", ".", "r", 1, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "issue-lock/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        UnlockIssue._apply_at("https://example.invalid", "o", "..", 1, creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "issue-lock/template",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        LockIssue._apply_at("https://bad{", "o", "r", 1, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "issue-lock/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid?q", creds)?.lock()
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "issue-lock/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid#f", creds)?
            .unlock()
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestIssueLock("49804", "default", None, ""))
    test(_TestIssueLock("49805", "off-topic", LockOffTopic, "off-topic"))
    test(_TestIssueLock("49806", "heated", LockTooHeated, "too heated"))
    test(_TestIssueLock("49807", "spam", LockSpam, "spam"))
    test(_TestIssueLock("49808", "resolved", LockResolved, "resolved"))
    test(_TestIssueLock("49809", "unlock", UnlockIssue, ""))
    test(_TestIssueLock("49810", "wrong-status", LockSpam, "spam", 200))
    test(_TestIssueLock("49811", "forbidden", UnlockIssue, "", 403))
    test(_TestIssueLock("49812", "invalid", LockSpam, "spam", 422))
    test(_TestIssueLock(
      "49813", "redirect", LockResolved, "resolved" where redirect = true))
    test(_TestIssueLock(
      "49814", "oo", LockTooHeated, "too heated" where oo = true))
    test(_TestIssueLock("49815", "oo-default", None, "" where oo = true))
    test(_TestIssueLock("49816", "oo-unlock", UnlockIssue, "" where oo = true))

class \nodoc\ iso _TestIssueLock is UnitTest
  let _port: String
  let _case: String
  let _action: (IssueLockReason | None | UnlockIssue)
  let _reason: String
  let _status: U16
  let _redirect: Bool
  let _oo: Bool

  new iso create(
    port: String,
    case_name: String,
    action: (IssueLockReason | None | UnlockIssue),
    reason: String,
    status: U16 = 204,
    redirect: Bool = false,
    oo: Bool = false)
  =>
    _port = port
    _case = case_name
    _action = action
    _reason = reason
    _status = status
    _redirect = redirect
    _oo = oo

  fun name(): String => "issue-lock/" + _case

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_user")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let issue = _IssueAssigneeTests.issue(url + "/custom", creds)?
    let action = _action
    let oo = _oo
    let status = _status
    let redirect = _redirect
    let verb = if action is UnlockIssue then "DELETE " else "PUT " end
    let path =
      if oo then "/custom/issues/42/lock" else "/repos/o/r/issues/7/lock" end
    let sent: String val =
      if _reason == "" then ""
      else "{\"lock_reason\":\"" + _reason + "\"}"
      end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        h.assert_true(request.contains(
          "\r\ncontent-length: " + sent.size().string() + "\r\n"))
        h.assert_true(request.at("\r\n\r\n" + sent, -4 - sent.size().isize()))
        if sent == "" then
          h.assert_false(request.contains("\r\ncontent-type:"))
        else
          h.assert_true(
            request.contains("\r\ncontent-type: application/json\r\n"))
        end
        if redirect then
          if request.at(verb + path + " HTTP/1.1\r\n") then
            return _TestRedirectResponse("307 Temporary Redirect", "/mid")
          elseif request.at(verb + "/mid HTTP/1.1\r\n") then
            return _TestRedirectResponse("308 Permanent Redirect", "/done")
          end
          h.assert_true(request.at(verb + "/done HTTP/1.1\r\n"))
        else
          h.assert_true(request.at(verb + path + " HTTP/1.1\r\n"))
        end
        if status == 204 then return "HTTP/1.1 204 No Content\r\n\r\n" end
        "HTTP/1.1 " + status.string() + " Test\r\nContent-Length: 4\r\n\r\noops"
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status) =>
          let result =
            match \exhaustive\ action
            | UnlockIssue =>
              if oo then issue.unlock()
              else UnlockIssue._apply_at(url, "o", "r", 7, creds)
              end
            | None =>
              if oo then issue.lock()
              else LockIssue._apply_at(url, "o", "r", 7, creds)
              end
            | let reason: IssueLockReason =>
              if oo then issue.lock(reason)
              else LockIssue._apply_at(url, "o", "r", 7, creds, reason)
              end
            end
          result.next[None]({(value: req.DeletedOrError) =>
            match \exhaustive\ value
            | req.Deleted => h.assert_eq[U16](204, status)
            | let e: req.UnexpectedStatus if status != 204 =>
              _TestAssertRequestError(
                h, req.UnexpectedStatus(status, "oops"), e)
            | let e: req.RequestError => h.fail(e.message())
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
