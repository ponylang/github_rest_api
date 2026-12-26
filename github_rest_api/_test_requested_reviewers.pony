use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RequestedReviewerTests
  fun tests(test: PonyTest) =>
    test(_TestRequestedReviewerFields)
    test(_TestRequestedReviewerRead)
    test(_TestInvalidPathSegmentError[RequestedReviewers](
      "requested-reviewers/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[RequestedReviewersOrError] =>
        GetRequestedReviewers._apply_at(
          "https://example.invalid", "", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequest](
      "requested-reviewers/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestOrError] =>
        RemoveRequestedReviewers._apply_at(
          "https://example.invalid", "o", "..", 7, ["alex"], creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequest](
      "requested-reviewers/request-template",
      {(creds: req.Credentials): Promise[PullRequestOrError] =>
        RequestPullRequestReviewers._apply_at(
          "https://bad{", "o", "r", 7, ["alex"], creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequest](
      "requested-reviewers/rerequest-template",
      {(creds: req.Credentials): Promise[PullRequestOrError] =>
        RerequestPullRequestReviewers._apply_at(
          "https://bad{", "o", "r", 7, ["alex"], creds)
      } val))
    test(_TestReviewerWrite(RequestPullRequestReviewers, "48758", 201))
    test(_TestReviewerWrite(RerequestPullRequestReviewers, "48759", 201))
    test(_TestReviewerWrite(RemoveRequestedReviewers, "48760", 200))
    test(_TestReviewerWrite(RemoveRequestedReviewers, "48761", 307))
    test(_TestReviewerWrite(RemoveRequestedReviewers, "48762", 308))
    test(_TestReviewerWrite(RemoveRequestedReviewers, "48763", 302))
    test(_TestReviewerWrite(RemoveRequestedReviewers, "48764", 204))
    test(_TestReviewerWrite(RequestPullRequestReviewers, "48765", 422))
    test(_TestReviewerWrite(
      RerequestPullRequestReviewers, "48766", 201 where malformed = true))

  fun team(s: String): JSONObject =>
    JSONObject
      .update("id", I64(5612643745))
      .update("node_id", "node_" + s)
      .update("name", "name_" + s)
      .update("slug", "slug_" + s)
      .update("url", "api_" + s)
      .update("html_url", "web_" + s)

  fun mixed(): JSONObject =>
    JSONObject
      .update(
        "users", JSONArray.push(_TestUserJSON("a")).push(_TestUserJSON("b")))
      .update("teams", JSONArray.push(team("one")).push(team("two")))

class \nodoc\ _TestRequestedReviewerFields is UnitTest
  fun name(): String => "requested-reviewers/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = _RequestedReviewerTests.mixed()
    let converter = RequestedReviewersJSONConverter
    let r = converter(JSONNav(obj), creds)?
    h.assert_eq[USize](2, r.users.size())
    h.assert_eq[String]("login_a", r.users(0)?.login)
    h.assert_eq[String]("login_b", r.users(1)?.login)
    h.assert_eq[USize](2, r.teams.size())
    let team = r.teams(0)?
    h.assert_eq[I64](5612643745, team.id)
    h.assert_eq[String]("node_one", team.node_id)
    h.assert_eq[String]("name_one", team.name)
    h.assert_eq[String]("slug_one", team.slug)
    h.assert_eq[String]("api_one", team.url)
    h.assert_eq[String]("web_one", team.html_url)
    h.assert_eq[String]("slug_two", r.teams(1)?.slug)
    let users = converter(JSONNav(obj.update("teams", JSONArray)), creds)?
    h.assert_eq[USize](2, users.users.size())
    h.assert_eq[String]("login_b", users.users(1)?.login)
    h.assert_eq[USize](0, users.teams.size())
    let teams = converter(JSONNav(obj.update("users", JSONArray)), creds)?
    h.assert_eq[USize](0, teams.users.size())
    h.assert_eq[USize](2, teams.teams.size())
    h.assert_eq[String]("slug_two", teams.teams(1)?.slug)
    let empty = JSONObject.update("users", JSONArray).update("teams", JSONArray)
    let none = converter(JSONNav(empty), creds)?
    h.assert_eq[USize](0, none.users.size())
    h.assert_eq[USize](0, none.teams.size())
    _TestRequiredFields(h, converter, obj, ["users"; "teams"])
    _TestRequiredFields(
      h,
      RequestedTeamJSONConverter,
      _RequestedReviewerTests.team("x"),
      ["id"; "node_id"; "name"; "slug"; "url"; "html_url"])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("users", None)
        ("teams", JSONObject)
        ("users", JSONArray.push(_TestUserJSON("ok")).push(None))
        ("teams", JSONArray.push(_RequestedReviewerTests.team("ok"))
          .push(JSONObject)) ])

class \nodoc\ _TestRequestedReviewerRead is UnitTest
  fun name(): String => "requested-reviewers/read"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48757"
    let url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let responder: _Responder =
      {(request: String): String =>
        let body = _RequestedReviewerTests.mixed().print()
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + consume body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, url, creds) =>
          GetRequestedReviewers._apply_at(url, "o", "r", 7, creds)
            .next[None]({(result: RequestedReviewersOrError) =>
              match \exhaustive\ result
              | let r: RequestedReviewers =>
                try
                  h.assert_eq[String]("login_a", r.users(0)?.login)
                  h.assert_eq[String]("slug_one", r.teams(0)?.slug)
                else
                  h.fail("missing user or team")
                end
              | let e: req.RequestError => h.fail(e.message())
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestReviewerWrite is UnitTest
  let _operation: _ReviewerOperation
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(
    operation: _ReviewerOperation,
    port: String,
    status: U16,
    malformed: Bool = false)
  =>
    _operation = operation
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    let action =
      match \exhaustive\ _operation
      | RequestPullRequestReviewers => "request"
      | RerequestPullRequestReviewers => "rerequest"
      | RemoveRequestedReviewers => "remove"
      end
    "requested-reviewers/" + action + "/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_rr")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let pr = _ReviewCommentTestFixture.pr(url, creds)?
    let status = _status
    let op = _operation
    let malformed = _malformed
    let replay = (status == 307) or (status == 308)
    let success = (status == 200) or (status == 201) or replay
    let responder: _Responder =
      {(request: String)(status, op, malformed, replay): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_rr\r\n") or
          not _TestWriteBodyMatches(
            request, """{"reviewers":["alex"],"team_reviewers":["core"]}""")
        then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if op is RemoveRequestedReviewers then
          if request.at("DELETE /mock/pulls/7/requested_reviewers HTTP/1.1\r\n")
          then
            if replay or (status == 302) then
              return "HTTP/1.1 " + status.string() + " Redirect\r\n" +
                "Location: /new\r\nContent-Length: 0\r\n\r\n"
            end
          elseif not request.at("DELETE /new HTTP/1.1\r\n") then
            return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
          end
        end
        if status == 422 then
          return "HTTP/1.1 422 Invalid\r\nContent-Length: 4\r\n\r\noops"
        elseif status == 204 then
          return "HTTP/1.1 204 No Content\r\n\r\n"
        end
        let code =
          if op is RemoveRequestedReviewers then "200" else "201" end
        var obj = _TestPullRequestJSON("server")
        if malformed then
          obj =
            obj.update(
              "base", _TestPullRequestBaseJSON("x").update("user", None))
        end
        let body = obj.print()
        "HTTP/1.1 " + code + " Result\r\nContent-Length: " +
          body.size().string() + "\r\n\r\n" + consume body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, pr, op, success, status, malformed) =>
          let p =
            match \exhaustive\ op
            | RequestPullRequestReviewers =>
              pr.request_reviewers(["alex"], ["core"])
            | RerequestPullRequestReviewers =>
              pr.rerequest_reviewers(["alex"], ["core"])
            | RemoveRequestedReviewers =>
              pr.remove_requested_reviewers(["alex"], ["core"])
            end
          p.next[None]({(result: PullRequestOrError) =>
            match result
            | let updated: PullRequest if success and not malformed =>
              h.assert_eq[String]("ptitle_server", updated.title)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if not success =>
              let body = if status == 422 then "oops" else "" end
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
