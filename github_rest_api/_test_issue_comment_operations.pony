use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CommentTestRepository
  fun apply(base_url: String, creds: req.Credentials): Repository ? =>
    let json = _TestRepositoryJSON("x")
      .update("issue_comment_url", base_url + "/comments{/number}")
    RepositoryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _IssueCommentOperationTests
  fun tests(test: PonyTest) =>
    test(_TestManageIssueComment)
    test(_TestInvalidCommentTemplate)
    test(_TestInvalidCommentListTemplate)
    test(_TestFollowsNextPage[IssueComment](
      "repository-comments/follows-next-page",
      "48296",
      _TestIssueCommentJSON("one"),
      _TestIssueCommentJSON("two"),
      "body_one",
      "body_two",
      {(c: IssueComment): String => c.body } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        GetRepositoryIssueComments._apply_at(base_url, "o", "r", creds)
      } val))

class \nodoc\ _TestManageIssueComment is UnitTest
  fun name(): String => "repository-comments/get-update-delete"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48297"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root),
        _TestToken("ghp_comment")?,
        sslctx)
    let repo = _CommentTestRepository(base_url, creds)?
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_comment\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /comments/83 HTTP/1.1\r\n") then
          _CommentResponse(base_url + "/original", "initial")
        elseif request.at("PATCH /original HTTP/1.1\r\n") and
          _IsCommentBody(request, "edited")
        then
          _CommentResponse(base_url + "/updated", "edited")
        elseif request.at("DELETE /updated HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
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
        {()(h, repo) =>
          repo.get_issue_comment(83).next[None](
            {(result: IssueCommentOrError) =>
              match \exhaustive\ result
              | let c: IssueComment =>
                h.assert_eq[String]("initial", c.body)
                c.update("edited").next[None](_CheckUpdatedComment~apply(h))
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _IsCommentBody
  fun apply(request: String, expected: String): Bool =>
    try
      let body: String val = request.substring(request.find("\r\n\r\n")? + 4)
      let obj = JSONParser.parse(body) as JSONObject
      JSONNav(obj)("body").as_string()? == expected
    else
      false
    end

primitive \nodoc\ _CommentResponse
  fun apply(url: String, body: String): String =>
    let data = _TestIssueCommentObjectJSON("x")
      .update("url", url)
      .update("body", body)
      .print()
    "HTTP/1.1 200 OK\r\nContent-Length: " + data.size().string() +
      "\r\n\r\n" + consume data

primitive \nodoc\ _CheckUpdatedComment
  fun apply(h: TestHelper, result: IssueCommentOrError) =>
    match \exhaustive\ result
    | let c: IssueComment =>
      h.assert_eq[String]("edited", c.body)
      c.delete().next[None]({(deleted: req.DeletedOrError) =>
        match \exhaustive\ deleted
        | req.Deleted => h.complete(true)
        | let e: req.RequestError =>
          h.fail(e.message())
          h.complete(false)
        end
      })
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

class \nodoc\ _TestInvalidCommentTemplate is UnitTest
  fun name(): String => "repository-comments/invalid-template"

  fun ref apply(h: TestHelper) ? =>
    let repo =
      _CommentTestRepository("https://invalid{", _TestDummyCredentials(h))?
    h.long_test(2_000_000_000)
    repo.get_issue_comment(83).next[None]({(result: IssueCommentOrError) =>
      match result
      | let _: req.InvalidURL => None
      else h.fail("expected InvalidURL")
      end
      h.complete(true)
    })

class \nodoc\ _TestInvalidCommentListTemplate is UnitTest
  fun name(): String => "repository-comments/list-invalid-template"

  fun ref apply(h: TestHelper) ? =>
    let repo =
      _CommentTestRepository("https://invalid{", _TestDummyCredentials(h))?
    h.long_test(2_000_000_000)
    repo.get_issue_comments().next[None](
      {(result: (PaginatedList[IssueComment] | req.RequestError)) =>
        match result
        | let _: req.InvalidURL => None
        else h.fail("expected InvalidURL")
        end
        h.complete(true)
      })
