use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ReviewFixture
  fun apply(b: String): JSONObject =>
    JSONObject
      .update("id", I64(401))
      .update("node_id", "node_" + b)
      .update("user", _TestUserJSON(b))
      .update("body", "body_" + b)
      .update("state", "CHANGES_REQUESTED")
      .update("commit_id", "sha_" + b)
      .update("html_url", "html_" + b)
      .update("pull_request_url", "pr_" + b)
      .update("author_association", "MEMBER")
      .update("submitted_at", "2026-10-30T09:07:43Z")

  fun review(base_url: String, creds: req.Credentials): PullRequestReview ? =>
    let obj = apply("x").update("pull_request_url", base_url + "/mock/pulls/7")
    PullRequestReviewJSONConverter(JSONNav(obj), creds)?

primitive \nodoc\ _PullRequestReviewTests
  fun tests(test: PonyTest) =>
    test(_TestReviewFields)
    test(_TestReviewOptionals)
    test(_TestReviewChain)
    test(_TestFollowsNextPage[PullRequestReview](
      "pull-request-reviews/next",
      "48660",
      JSONArray.push(_ReviewFixture("first")).print(),
      JSONArray.push(_ReviewFixture("second").update("id", I64(402))).print(),
      "body_first",
      "body_second",
      {(r: PullRequestReview): String => r.body } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
      =>
        GetPullRequestReviews._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestFollowsNextPage[PullRequestReviewComment](
      "pull-request-reviews/comments-next",
      "48661",
      JSONArray.push(_TestPullRequestReviewCommentJSON("first")).print(),
      JSONArray.push(_TestPullRequestReviewCommentJSON("second")).print(),
      "prrc_body_first",
      "prrc_body_second",
      {(c: PullRequestReviewComment): String => c.body } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetPullRequestReviewCommentsForReview._apply_at(
          base_url, "o", "r", 7, 401, creds)
      } val))

    let segments: Array[(String, String)] val =
      [("empty", ""); ("dot", "."); ("dotdot", "..")]
    for (desc, bad) in segments.values() do
      test(_TestInvalidPathSegmentError[PullRequestReview](
        "pull-request-reviews/owner/" + desc,
        "Owner cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(bad): Promise[PullRequestReviewOrError] =>
          GetPullRequestReview._apply_at(
            "https://example.invalid", bad, "r", 7, 401, creds)
        } val))
      test(_TestInvalidPathSegmentError[PaginatedList[PullRequestReview]](
        "pull-request-reviews/repo/" + desc,
        "Repository cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(bad)
          : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
        =>
          GetPullRequestReviews._apply_at(
            "https://example.invalid", "o", bad, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[PullRequestReviewComment]](
      "pull-request-reviews/invalid-template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetPullRequestReviewCommentsForReview._apply_at(
          "https://bad{", "o", "r", 7, 401, creds)
      } val))

class \nodoc\ _TestReviewFields is UnitTest
  fun name(): String => "pull-request-reviews/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _ReviewFixture("one")
    let creds = _TestDummyCredentials(h)
    let r = PullRequestReviewJSONConverter(JSONNav(obj), creds)?
    h.assert_eq[I64](401, r.id)
    h.assert_eq[String]("node_one", r.node_id)
    h.assert_eq[String]("login_one", r.user.login)
    h.assert_eq[String]("body_one", r.body)
    h.assert_eq[String]("CHANGES_REQUESTED", r.state)
    _TestAssertOptionalString(h, "sha_one", r.commit_id, "commit_id")
    h.assert_eq[String]("html_one", r.html_url)
    h.assert_eq[String]("pr_one", r.pull_request_url)
    h.assert_eq[String]("MEMBER", r.author_association)
    _TestAssertOptionalString(
      h, "2026-10-30T09:07:43Z", r.submitted_at, "submitted_at")
    _TestRequiredFields(
      h,
      PullRequestReviewJSONConverter,
      obj,
      [ "id"; "node_id"; "user"; "body"; "state"; "commit_id"; "html_url"
        "pull_request_url"; "author_association" ])

class \nodoc\ _TestReviewOptionals is UnitTest
  fun name(): String => "pull-request-reviews/optional-fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = _ReviewFixture("x")
    let nav = JSONNav(obj.update("commit_id", None))
    let deleted = PullRequestReviewJSONConverter(nav, creds)?
    h.assert_true(deleted.commit_id is None)
    _TestAssertOptionalString(
      h, "2026-10-30T09:07:43Z", deleted.submitted_at, "submitted_at")
    let pending = obj.update("state", "PENDING").update("body", "")
    let cases: Array[JSONObject] val =
      [pending.remove("submitted_at"); pending.update("submitted_at", None)]
    for item in cases.values() do
      let r = PullRequestReviewJSONConverter(JSONNav(item), creds)?
      h.assert_eq[String]("PENDING", r.state)
      h.assert_eq[String]("", r.body)
      h.assert_true(r.submitted_at is None)
      _TestAssertOptionalString(h, "sha_x", r.commit_id, "commit_id")
    end
    _TestRejectsMalformed(
      h,
      PullRequestReviewJSONConverter,
      obj,
      [ ("user", None)
        ("user", JSONObject)
        ("commit_id", I64(4))
        ("submitted_at", false) ])

class \nodoc\ _TestReviewChain is UnitTest
  fun name(): String => "pull-request-reviews/get-then-comments"

  fun ref apply(h: TestHelper) ? =>
    let port = "48662"
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_rev")?, sslctx)
    let base_url = _TestURL(_TestHost(), port, "")
    let review: String =
      _ReviewFixture("x")
        .update("id", I64(5612643745))
        .update("pull_request_url", base_url + "/other")
        .print()
    let comments: String =
      JSONArray
        .push(
          _TestPullRequestReviewCommentJSON("ok")
            .update("pull_request_review_id", I64(5612643745)))
        .print()
    let responder: _Responder =
      {(request: String)(review, comments): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_rev\r\n") then
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        let body =
          if request.at(
            "GET /repos/o/r/pulls/7/reviews/5612643745 HTTP/1.1\r\n")
          then
            review
          elseif request.at(
            "GET /other/reviews/5612643745/comments HTTP/1.1\r\n")
          then
            comments
          else
            return "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
          end
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          GetPullRequestReview._apply_at(
            base_url, "o", "r", 7, 5612643745, creds)
            .next[None]({(result: PullRequestReviewOrError) =>
              match \exhaustive\ result
              | let r: PullRequestReview =>
                h.assert_eq[String]("body_x", r.body)
                r.get_comments().next[None](
                  {(page: (PaginatedList[PullRequestReviewComment]
                    | req.RequestError))
                  =>
                    match \exhaustive\ page
                    | let cs: PaginatedList[PullRequestReviewComment] =>
                      try
                        h.assert_eq[String]("prrc_body_ok", cs.results(0)?.body)
                        h.complete(true)
                      else h.complete(false)
                      end
                    | let e: req.RequestError =>
                      h.fail(e.message())
                      h.complete(false)
                    end
                  })
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)
