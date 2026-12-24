use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _PullListRepository
  fun apply(base_url: String, creds: req.Credentials): Repository ? =>
    let json = _TestRepositoryJSON("x")
      .update("pulls_url", base_url + "/custom{/number}")
    RepositoryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _PullListTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPullListTemplate)
    test(_TestInvalidPullListBaseURL)
    test(_TestNullPullBaseUser)
    test(_TestPullConversation)
    test(_TestFollowsNextPage[PullRequest](
      "pull-list/follows-next-page",
      "48307",
      JSONArray.push(_TestPullRequestJSON("one")).print(),
      JSONArray.push(_TestPullRequestJSON("two")).print(),
      "ptitle_one",
      "ptitle_two",
      {(pr: PullRequest): String => pr.title } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        GetRepositoryPullRequests._apply_at(base_url, "o", "r", creds)
      } val))

class \nodoc\ _TestInvalidPullListTemplate is UnitTest
  fun name(): String => "pull-list/invalid-template"

  fun ref apply(h: TestHelper) ? =>
    let repo =
      _PullListRepository("https://invalid{", _TestDummyCredentials(h))?
    h.long_test(2_000_000_000)
    repo.get_pull_requests().next[None](
      {(result: (PaginatedList[PullRequest] | req.RequestError)) =>
        match result
        | let e: req.InvalidURL =>
          h.assert_ne[String]("Unable to parse URL", e.message())
        else h.fail("expected InvalidURL")
        end
        h.complete(true)
      })

class \nodoc\ _TestInvalidPullListBaseURL is UnitTest
  fun name(): String => "pull-list/invalid-base-url"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    h.long_test(2_000_000_000)
    GetRepositoryPullRequests._apply_at("https://invalid{", "o", "r", creds)
      .next[None]({(result: (PaginatedList[PullRequest] | req.RequestError)) =>
        match result
        | let e: req.InvalidURL =>
          h.assert_ne[String]("Unable to parse URL", e.message())
        else h.fail("expected InvalidURL")
        end
        h.complete(true)
      })

class \nodoc\ _TestNullPullBaseUser is UnitTest
  fun name(): String => "pull-list/null-base-user"

  fun ref apply(h: TestHelper) =>
    let bad = _TestPullRequestJSON("bad")
      .update("base", _TestPullRequestBaseJSON("bad").update("user", None))
    let data = JSONArray.push(_TestPullRequestJSON("ok")).push(bad)
    let p = Promise[(PaginatedList[PullRequest] | req.RequestError)]
    h.long_test(2_000_000_000)
    p.next[None]({(result: (PaginatedList[PullRequest] | req.RequestError)) =>
      h.assert_true(result is req.ConversionFailed)
      h.complete(true)
    })
    let converter =
      PaginatedListJSONConverter[PullRequest](PullRequestJSONConverter)
    PaginatedResultReceiver[PullRequest](p, converter)
      .success(JSONNav(data), "", _TestDummyCredentials(h))

class \nodoc\ _TestPullConversation is UnitTest
  fun name(): String => "pull-list/conversation"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48308"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_pull")?, sslctx)
    let data = _TestPullRequestJSON("x")
      .update("comments_url", base_url + "/conversation")
    let pr = PullRequestJSONConverter(JSONNav(data), creds)?
    let text = "First line\n\"quoted\""
    let responder: _Responder =
      {(request: String)(text): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_pull\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /conversation HTTP/1.1\r\n") then
          let page = _TestIssueCommentJSON("before")
          "HTTP/1.1 200 OK\r\nContent-Length: " + page.size().string() +
            "\r\n\r\n" + page
        elseif request.at("POST /conversation HTTP/1.1\r\n") and
          _IsCommentBody(request, text)
        then
          let created = _TestIssueCommentObjectJSON("after").print()
          "HTTP/1.1 201 Created\r\nContent-Length: " +
            created.size().string() + "\r\n\r\n" + consume created
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, pr, text) =>
          pr.get_comments().next[None](
            {(result: (PaginatedList[IssueComment] | req.RequestError)) =>
              match \exhaustive\ result
              | let page: PaginatedList[IssueComment] =>
                _TestCheckPage[IssueComment](
                  h,
                  page,
                  "body_before",
                  {(c: IssueComment): String => c.body } val)
                pr.create_comment(text).next[None](_CheckPullComment~apply(h))
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _CheckPullComment
  fun apply(h: TestHelper, result: IssueCommentOrError) =>
    match \exhaustive\ result
    | let c: IssueComment =>
      h.assert_eq[String]("body_after", c.body)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end
