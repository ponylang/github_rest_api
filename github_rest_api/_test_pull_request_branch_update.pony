use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _BranchUpdateTests
  fun pr(url: String, creds: req.Credentials): PullRequest ? =>
    let data = _TestPullRequestJSON("x").update("url", url)
    PullRequestJSONConverter(JSONNav(data), creds)?

  fun tests(test: PonyTest) =>
    test(_TestBranchUpdateFields)
    test(_TestInvalidPathSegmentError[PullRequestBranchUpdate](
      "branch-update/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestBranchUpdateOrError] =>
        UpdatePullRequestBranch._apply_at(
          "https://example.invalid", ".", "r", 1, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestBranchUpdate](
      "branch-update/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestBranchUpdateOrError] =>
        UpdatePullRequestBranch._apply_at(
          "https://example.invalid", "o", "", 1, creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequestBranchUpdate](
      "branch-update/template",
      {(creds: req.Credentials): Promise[PullRequestBranchUpdateOrError] =>
        UpdatePullRequestBranch._apply_at("https://bad{", "o", "r", 1, creds)
      } val))
    for (label, suffix) in [("query", "?x"); ("fragment", "#x")].values() do
      test(_TestInvalidPathSegmentError[PullRequestBranchUpdate](
        "branch-update/" + label,
        "Expected a pull request URL without a query or fragment",
        {(creds: req.Credentials): Promise[PullRequestBranchUpdateOrError] =>
          try
            let url: String val = "https://example.invalid" + suffix
            _BranchUpdateTests.pr(url, creds)?.update_branch()
          else
            Promise[PullRequestBranchUpdateOrError]
              .> apply(req.ConversionFailed)
          end
        } val))
    end
    let success = """{"message":"updating","url":"pr"}"""
    test(_TestBranchUpdateResponse("49708", 202, success, "accepted"))
    test(_TestBranchUpdateResponse("49709", 200, success, "wrong-status"))
    test(_TestBranchUpdateResponse("49710", 422, "stale", "stale"))
    test(_TestBranchUpdateResponse("49711", 202, "[]", "nonobject"))
    test(_TestBranchUpdateResponse("49712", 202, "{", "invalid-json"))
    test(_TestBranchUpdateResponse(
      "49713", 202, success, "redirect" where redirect = true))
    test(_TestBranchUpdateResponse(
      "49714", 202, success, "redirect-oo" where redirect = true, oo = true))

class \nodoc\ iso _TestBranchUpdateFields is UnitTest
  fun name(): String => "branch-update/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let convert = PullRequestBranchUpdateJSONConverter
    let empty = convert(JSONNav(JSONObject), creds)?
    h.assert_true(empty.message is None)
    h.assert_true(empty.url is None)
    let obj = JSONObject.update("message", "ok").update("url", "address")
    let text = convert(JSONNav(obj.update("url", None)), creds)?
    h.assert_eq[String]("ok", text.message as String)
    h.assert_true(text.url is None)
    let link = convert(JSONNav(obj.update("message", None)), creds)?
    h.assert_true(link.message is None)
    h.assert_eq[String]("address", link.url as String)
    for field in ["message"; "url"].values() do
      try
        convert(JSONNav(obj.update(field, false)), creds)?
        h.fail("accepted invalid " + field)
      end
    end

class \nodoc\ iso _TestBranchUpdateResponse is UnitTest
  let _port: String
  let _status: U16
  let _body: String
  let _label: String
  let _redirect: Bool
  let _oo: Bool

  new iso create(
    port: String,
    status: U16,
    body: String,
    case_name: String,
    redirect: Bool = false,
    oo: Bool = false)
  =>
    _port = port
    _status = status
    _body = body
    _label = case_name
    _redirect = redirect
    _oo = oo

  fun name(): String => "branch-update/" + _label

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_user")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let pr = _BranchUpdateTests.pr(url + "/mock", creds)?
    let status = _status
    let body = _body
    let oo = _oo
    let redirect = _redirect
    let path = if oo then "/mock" else "/repos/o/r/pulls/1" end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        h.assert_true(
          _TestWriteBodyMatches(request, """{"expected_head_sha":"abc"}"""))
        if request.at("PUT " + path + "/update-branch HTTP/1.1\r\n") then
          if redirect then
            return _TestRedirectResponse("307 Temporary Redirect", "/mid")
          end
        elseif redirect and request.at("PUT /mid HTTP/1.1\r\n") then
          return _TestRedirectResponse("308 Permanent Redirect", "/done")
        else
          h.assert_true(redirect and request.at("PUT /done HTTP/1.1\r\n"))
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
        {()(h, oo, status, body) =>
          let result =
            if oo then
              pr.update_branch("abc")
            else
              UpdatePullRequestBranch._apply_at(url, "o", "r", 1, creds, "abc")
            end
          result.next[None]({(value: PullRequestBranchUpdateOrError) =>
            match value
            | let e: req.UnexpectedStatus if status != 202 =>
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | req.ConversionFailed if body == "[]" => None
            | req.InvalidJSON if body == "{" => None
            | let update: PullRequestBranchUpdate
              if (status == 202) and (body != "[]") and (body != "{")
            =>
              try
                h.assert_eq[String]("updating", update.message as String)
                h.assert_eq[String]("pr", update.url as String)
              else
                h.fail("missing update fields")
              end
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("unexpected success")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
