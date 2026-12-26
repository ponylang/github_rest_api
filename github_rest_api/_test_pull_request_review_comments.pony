use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ReviewCommentTestFixture
  fun repo(base_url: String, creds: req.Credentials): Repository ? =>
    let json =
      _TestRepositoryJSON("x")
        .update("pulls_url", base_url + "/mock/pulls{/number}")
    RepositoryJSONConverter(JSONNav(json), creds)?

  fun pr(base_url: String, creds: req.Credentials): PullRequest ? =>
    let json =
      _TestPullRequestJSON("x")
        .update("url", base_url + "/mock/pulls/7")
    PullRequestJSONConverter(JSONNav(json), creds)?

  fun comment(
    base_url: String,
    creds: req.Credentials,
    id: I64 = 301)
    : PullRequestReviewComment ?
  =>
    let json =
      _TestPullRequestReviewCommentJSON("x")
        .update("in_reply_to_id", None)
        .update("id", id)
        .update("url", base_url + "/mock/pulls/comments/" + id.string())
        .update("pull_request_url", base_url + "/mock/pulls/7")
    PullRequestReviewCommentJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _PullRequestReviewCommentTests
  fun tests(test: PonyTest) =>
    let format_comment =
      {(c: PullRequestReviewComment): String =>
        c.id.string() + ":" + c.path + ":" + c.body
      } val
    let page1: String =
      JSONArray.push(_TestPullRequestReviewCommentJSON("first")).print()
    let page2: String =
      JSONArray.push(_TestPullRequestReviewCommentJSON("second")).print()
    let exp1 = "301:src/first.pony:prrc_body_first"
    let exp2 = "301:src/second.pony:prrc_body_second"

    test(_TestFollowsNextPage[PullRequestReviewComment](
      "pr-review-comments/repo-list-follows-next-page",
      "48618",
      page1,
      page2,
      exp1,
      exp2,
      format_comment,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetRepositoryPullRequestReviewComments._apply_at(
          base_url, "o", "r", creds)
      } val))
    test(_TestFollowsNextPage[PullRequestReviewComment](
      "pr-review-comments/repo-list-oo-follows-next-page",
      "48619",
      page1,
      page2,
      exp1,
      exp2,
      format_comment,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          _ReviewCommentTestFixture.repo(base_url, creds)?
            .get_pull_request_review_comments()
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestFollowsNextPage[PullRequestReviewComment](
      "pr-review-comments/pr-list-follows-next-page",
      "48620",
      page1,
      page2,
      exp1,
      exp2,
      format_comment,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetPullRequestReviewComments._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestFollowsNextPage[PullRequestReviewComment](
      "pr-review-comments/pr-list-oo-follows-next-page",
      "48621",
      page1,
      page2,
      exp1,
      exp2,
      format_comment,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.get_review_comments()
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestGetPRReviewComment200And404)
    test(_TestRepoGetPRReviewComment200And404)
    test(_TestCreatePRReviewCommentChain)
    test(_TestReplyPRReviewCommentChain)
    test(_TestUpdatePRReviewCommentChain)
    test(_TestDeletePRReviewCommentChain)
    test(_TestReviewCommentListQueryParams)
    test(_TestReviewCommentCreateBody)
    test(_TestReviewCommentURLValidBoundaries)
    _register_path_segment_tests(test)
    _register_invalid_template_tests(test)

  fun _register_path_segment_tests(test: PonyTest) =>
    let bad_segments: Array[(String, String)] val =
      [("empty", ""); ("dot", "."); ("dotdot", "..")]
    let owner_err = "Owner cannot be empty, \".\", or \"..\""
    let repo_err = "Repository cannot be empty, \".\", or \"..\""
    for (desc, bad) in bad_segments.values() do
      test(_TestInvalidPathSegmentError[
        PaginatedList[PullRequestReviewComment]](
        "pr-review-comments/repo-list-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[
            (PaginatedList[PullRequestReviewComment] | req.RequestError)]
        =>
          GetRepositoryPullRequestReviewComments._apply_at(
            "https://example.invalid", bad, "r", creds)
        } val))
      test(_TestInvalidPathSegmentError[
        PaginatedList[PullRequestReviewComment]](
        "pr-review-comments/repo-list-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[
            (PaginatedList[PullRequestReviewComment] | req.RequestError)]
        =>
          GetRepositoryPullRequestReviewComments._apply_at(
            "https://example.invalid", "o", bad, creds)
        } val))
      test(_TestInvalidPathSegmentError[
        PaginatedList[PullRequestReviewComment]](
        "pr-review-comments/pr-list-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[
            (PaginatedList[PullRequestReviewComment] | req.RequestError)]
        =>
          GetPullRequestReviewComments._apply_at(
            "https://example.invalid", bad, "r", 7, creds)
        } val))
      test(_TestInvalidPathSegmentError[
        PaginatedList[PullRequestReviewComment]](
        "pr-review-comments/pr-list-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[
            (PaginatedList[PullRequestReviewComment] | req.RequestError)]
        =>
          GetPullRequestReviewComments._apply_at(
            "https://example.invalid", "o", bad, 7, creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/get-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          GetPullRequestReviewComment._apply_at(
            "https://example.invalid", bad, "r", 301, creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/get-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          GetPullRequestReviewComment._apply_at(
            "https://example.invalid", "o", bad, 301, creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/create-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          CreatePullRequestReviewComment._apply_at(
            "https://example.invalid",
            bad,
            "r",
            7,
            "text",
            "abc",
            "a.pony",
            FileComment,
            creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/create-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          CreatePullRequestReviewComment._apply_at(
            "https://example.invalid",
            "o",
            bad,
            7,
            "text",
            "abc",
            "a.pony",
            FileComment,
            creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/reply-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          CreatePullRequestReviewCommentReply._apply_at(
            "https://example.invalid", bad, "r", 7, 301, "reply", creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/reply-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          CreatePullRequestReviewCommentReply._apply_at(
            "https://example.invalid", "o", bad, 7, 301, "reply", creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/update-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          UpdatePullRequestReviewComment._apply_at(
            "https://example.invalid", bad, "r", 301, "edit", creds)
        } val))
      test(_TestInvalidPathSegmentError[PullRequestReviewComment](
        "pr-review-comments/update-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[PullRequestReviewCommentOrError]
        =>
          UpdatePullRequestReviewComment._apply_at(
            "https://example.invalid", "o", bad, 301, "edit", creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "pr-review-comments/delete-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          DeletePullRequestReviewComment._apply_at(
            "https://example.invalid", bad, "r", 301, creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "pr-review-comments/delete-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          DeletePullRequestReviewComment._apply_at(
            "https://example.invalid", "o", bad, 301, creds)
        } val))
    end

  fun _register_invalid_template_tests(test: PonyTest) =>
    test(_TestInvalidWriteTemplate[PaginatedList[PullRequestReviewComment]](
      "pr-review-comments/invalid-template/repo-list",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetRepositoryPullRequestReviewComments._apply_at(
          "https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[PullRequestReviewComment]](
      "pr-review-comments/invalid-template/pr-list",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetPullRequestReviewComments._apply_at(
          "https://invalid{", "o", "r", 7, creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequestReviewComment](
      "pr-review-comments/invalid-template/get",
      {(creds: req.Credentials): Promise[PullRequestReviewCommentOrError] =>
        GetPullRequestReviewComment._apply_at(
          "https://invalid{", "o", "r", 301, creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequestReviewComment](
      "pr-review-comments/invalid-template/create",
      {(creds: req.Credentials): Promise[PullRequestReviewCommentOrError] =>
        CreatePullRequestReviewComment._apply_at(
          "https://invalid{",
          "o",
          "r",
          7,
          "text",
          "abc",
          "a.pony",
          FileComment,
          creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequestReviewComment](
      "pr-review-comments/invalid-template/reply",
      {(creds: req.Credentials): Promise[PullRequestReviewCommentOrError] =>
        CreatePullRequestReviewCommentReply._apply_at(
          "https://invalid{", "o", "r", 7, 301, "reply", creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequestReviewComment](
      "pr-review-comments/invalid-template/update",
      {(creds: req.Credentials): Promise[PullRequestReviewCommentOrError] =>
        UpdatePullRequestReviewComment._apply_at(
          "https://invalid{", "o", "r", 301, "edit", creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "pr-review-comments/invalid-template/delete",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeletePullRequestReviewComment._apply_at(
          "https://invalid{", "o", "r", 301, creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[PullRequestReviewComment]](
      "pr-review-comments/invalid-template/repo-list-oo",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          _ReviewCommentTestFixture.repo("https://invalid{", creds)?
            .get_pull_request_review_comments()
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[PullRequestReviewComment](
      "pr-review-comments/invalid-template/repo-get-oo",
      {(creds: req.Credentials): Promise[PullRequestReviewCommentOrError] =>
        try
          _ReviewCommentTestFixture.repo("https://invalid{", creds)?
            .get_pull_request_review_comment(301)
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ _TestGetPRReviewComment200And404 is UnitTest
  fun name(): String => "pr-review-comments/get-200-and-404"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48622"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_prrc")?, sslctx)
    let ok_body: String = _TestPullRequestReviewCommentJSON("ok").print()
    let responder: _Responder =
      {(request: String)(ok_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_prrc\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /repos/o/r/pulls/comments/301 HTTP/1.1\r\n")
        then
          "HTTP/1.1 200 OK\r\nContent-Length: " + ok_body.size().string() +
            "\r\n\r\n" + ok_body
        elseif request.at("GET /repos/o/r/pulls/comments/999 HTTP/1.1\r\n")
        then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
        {()(h, base_url, creds) =>
          GetPullRequestReviewComment._apply_at(base_url, "o", "r", 301, creds)
            .next[None]({(result: PullRequestReviewCommentOrError)(h, base_url,
              creds)
            =>
              match \exhaustive\ result
              | let c: PullRequestReviewComment =>
                h.assert_eq[I64](301, c.id)
                h.assert_eq[String]("prrc_body_ok", c.body)
                GetPullRequestReviewComment._apply_at(
                  base_url, "o", "r", 999, creds)
                  .next[None]({(r2: PullRequestReviewCommentOrError)(h) =>
                    match \exhaustive\ r2
                    | let s: req.UnexpectedStatus =>
                      h.assert_eq[U16](404, s.status())
                      h.complete(true)
                    | let e: req.RequestError =>
                      h.fail("Expected 404, got " + e.message())
                      h.complete(false)
                    | let _: PullRequestReviewComment =>
                      h.fail("Expected 404, got comment")
                      h.complete(false)
                    end
                  })
              | let e: req.RequestError =>
                h.fail("Expected comment, got " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestRepoGetPRReviewComment200And404 is UnitTest
  fun name(): String => "pr-review-comments/repo-get-200-and-404"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48623"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_prrc")?, sslctx)
    let repo = _ReviewCommentTestFixture.repo(base_url, creds)?
    let ok_body: String = _TestPullRequestReviewCommentJSON("repo").print()
    let responder: _Responder =
      {(request: String)(ok_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_prrc\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /mock/pulls/comments/301 HTTP/1.1\r\n") then
          "HTTP/1.1 200 OK\r\nContent-Length: " + ok_body.size().string() +
            "\r\n\r\n" + ok_body
        elseif request.at("GET /mock/pulls/comments/999 HTTP/1.1\r\n") then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
          repo.get_pull_request_review_comment(301)
            .next[None]({(result: PullRequestReviewCommentOrError)(h, repo) =>
              match \exhaustive\ result
              | let c: PullRequestReviewComment =>
                h.assert_eq[String]("prrc_body_repo", c.body)
                repo.get_pull_request_review_comment(999)
                  .next[None]({(r2: PullRequestReviewCommentOrError)(h) =>
                    match \exhaustive\ r2
                    | let s: req.UnexpectedStatus =>
                      h.assert_eq[U16](404, s.status())
                      h.complete(true)
                    | let e: req.RequestError =>
                      h.fail("Expected 404, got " + e.message())
                      h.complete(false)
                    | let _: PullRequestReviewComment =>
                      h.fail("Expected 404, got comment")
                      h.complete(false)
                    end
                  })
              | let e: req.RequestError =>
                h.fail("Expected comment, got " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCreatePRReviewCommentChain is UnitTest
  fun name(): String => "pr-review-comments/create-201-and-422"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48624"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_prrc")?, sslctx)
    let pr = _ReviewCommentTestFixture.pr(base_url, creds)?
    let ok_fn: String = _TestPullRequestReviewCommentJSON("fn").print()
    let ok_oo: String = _TestPullRequestReviewCommentJSON("oo").print()
    let responder: _Responder =
      {(request: String)(ok_fn, ok_oo): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_prrc\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("POST /repos/o/r/pulls/7/comments HTTP/1.1\r\n") then
          "HTTP/1.1 201 Created\r\nContent-Length: " + ok_fn.size().string() +
            "\r\n\r\n" + ok_fn
        elseif request.at("POST /mock/pulls/7/comments HTTP/1.1\r\n") then
          "HTTP/1.1 201 Created\r\nContent-Length: " + ok_oo.size().string() +
            "\r\n\r\n" + ok_oo
        elseif request.at("POST /repos/o/r/pulls/8/comments HTTP/1.1\r\n") then
          "HTTP/1.1 422 Unprocessable Entity\r\nContent-Length: 0\r\n\r\n"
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
        {()(h, base_url, creds, pr) =>
          CreatePullRequestReviewComment._apply_at(
            base_url, "o", "r", 7, "fn", "abc", "a.pony", LineComment(5), creds)
            .next[None]({(r1: PullRequestReviewCommentOrError)(h, base_url,
              creds, pr)
            =>
              match \exhaustive\ r1
              | let c1: PullRequestReviewComment =>
                h.assert_eq[String]("prrc_body_fn", c1.body)
                pr.create_review_comment("oo", "abc", "a.pony", FileComment)
                  .next[None]({(r2: PullRequestReviewCommentOrError)(h,
                    base_url, creds)
                  =>
                    match \exhaustive\ r2
                    | let c2: PullRequestReviewComment =>
                      h.assert_eq[String]("prrc_body_oo", c2.body)
                      CreatePullRequestReviewComment._apply_at(
                        base_url,
                        "o",
                        "r",
                        8,
                        "bad",
                        "abc",
                        "a.pony",
                        LineComment(999),
                        creds)
                        .next[None]({(r3: PullRequestReviewCommentOrError)(h) =>
                          match \exhaustive\ r3
                          | let s: req.UnexpectedStatus =>
                            h.assert_eq[U16](422, s.status())
                            h.complete(true)
                          | let e: req.RequestError =>
                            h.fail("Expected 422, got " + e.message())
                            h.complete(false)
                          | let _: PullRequestReviewComment =>
                            h.fail("Expected 422, got comment")
                            h.complete(false)
                          end
                        })
                    | let e: req.RequestError =>
                      h.fail("Expected OO create 201, got " + e.message())
                      h.complete(false)
                    end
                  })
              | let e: req.RequestError =>
                h.fail("Expected create 201, got " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestReplyPRReviewCommentChain is UnitTest
  fun name(): String => "pr-review-comments/reply-201-and-404"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48625"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_prrc")?, sslctx)
    let comment = _ReviewCommentTestFixture.comment(base_url, creds)?
    let ok_fn: String =
      _TestPullRequestReviewCommentJSON("rfn")
        .update("id", I64(302))
        .update("in_reply_to_id", I64(301))
        .print()
    let ok_oo: String =
      _TestPullRequestReviewCommentJSON("roo")
        .update("id", I64(303))
        .update("in_reply_to_id", I64(301))
        .print()
    let responder: _Responder =
      {(request: String)(ok_fn, ok_oo): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_prrc\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at(
          "POST /repos/o/r/pulls/7/comments/301/replies HTTP/1.1\r\n")
        then
          "HTTP/1.1 201 Created\r\nContent-Length: " + ok_fn.size().string() +
            "\r\n\r\n" + ok_fn
        elseif request.at(
          "POST /mock/pulls/7/comments/301/replies HTTP/1.1\r\n")
        then
          "HTTP/1.1 201 Created\r\nContent-Length: " + ok_oo.size().string() +
            "\r\n\r\n" + ok_oo
        elseif request.at(
          "POST /repos/o/r/pulls/7/comments/999/replies HTTP/1.1\r\n")
        then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
        {()(h, base_url, creds, comment) =>
          CreatePullRequestReviewCommentReply._apply_at(
            base_url, "o", "r", 7, 301, "fn reply", creds)
            .next[None]({(r1: PullRequestReviewCommentOrError)(h, base_url,
              creds, comment)
            =>
              match \exhaustive\ r1
              | let c1: PullRequestReviewComment =>
                h.assert_eq[String]("prrc_body_rfn", c1.body)
                h.assert_eq[I64](302, c1.id)
                _TestAssertOptionalI64(
                  h, I64(301), c1.in_reply_to_id, "reply parent")
                comment.reply("oo reply")
                  .next[None]({(r2: PullRequestReviewCommentOrError)(h,
                    base_url, creds)
                  =>
                    match \exhaustive\ r2
                    | let c2: PullRequestReviewComment =>
                      h.assert_eq[String]("prrc_body_roo", c2.body)
                      h.assert_eq[I64](303, c2.id)
                      _TestAssertOptionalI64(
                        h, I64(301), c2.in_reply_to_id, "reply parent")
                      CreatePullRequestReviewCommentReply._apply_at(
                        base_url, "o", "r", 7, 999, "missing", creds)
                        .next[None]({(r3: PullRequestReviewCommentOrError)(h) =>
                          match \exhaustive\ r3
                          | let s: req.UnexpectedStatus =>
                            h.assert_eq[U16](404, s.status())
                            h.complete(true)
                          | let e: req.RequestError =>
                            h.fail("Expected 404, got " + e.message())
                            h.complete(false)
                          | let _: PullRequestReviewComment =>
                            h.fail("Expected 404, got comment")
                            h.complete(false)
                          end
                        })
                    | let e: req.RequestError =>
                      h.fail("Expected OO reply 201, got " + e.message())
                      h.complete(false)
                    end
                  })
              | let e: req.RequestError =>
                h.fail("Expected reply 201, got " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestUpdatePRReviewCommentChain is UnitTest
  fun name(): String => "pr-review-comments/update-200-and-422"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48626"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_prrc")?, sslctx)
    let comment = _ReviewCommentTestFixture.comment(base_url, creds)?
    let ok_fn: String = _TestPullRequestReviewCommentJSON("ufn").print()
    let ok_oo: String = _TestPullRequestReviewCommentJSON("uoo").print()
    let responder: _Responder =
      {(request: String)(ok_fn, ok_oo): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_prrc\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("PATCH /repos/o/r/pulls/comments/301 HTTP/1.1\r\n")
        then
          "HTTP/1.1 200 OK\r\nContent-Length: " + ok_fn.size().string() +
            "\r\n\r\n" + ok_fn
        elseif request.at("PATCH /mock/pulls/comments/301 HTTP/1.1\r\n") then
          "HTTP/1.1 200 OK\r\nContent-Length: " + ok_oo.size().string() +
            "\r\n\r\n" + ok_oo
        elseif request.at("PATCH /repos/o/r/pulls/comments/999 HTTP/1.1\r\n")
        then
          "HTTP/1.1 422 Unprocessable Entity\r\nContent-Length: 0\r\n\r\n"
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
        {()(h, base_url, creds, comment) =>
          UpdatePullRequestReviewComment._apply_at(
            base_url, "o", "r", 301, "fn edit", creds)
            .next[None]({(r1: PullRequestReviewCommentOrError)(h, base_url,
              creds, comment)
            =>
              match \exhaustive\ r1
              | let c1: PullRequestReviewComment =>
                h.assert_eq[String]("prrc_body_ufn", c1.body)
                comment.update("oo edit")
                  .next[None]({(r2: PullRequestReviewCommentOrError)(h,
                    base_url, creds)
                  =>
                    match \exhaustive\ r2
                    | let c2: PullRequestReviewComment =>
                      h.assert_eq[String]("prrc_body_uoo", c2.body)
                      UpdatePullRequestReviewComment._apply_at(
                        base_url, "o", "r", 999, "", creds)
                        .next[None]({(r3: PullRequestReviewCommentOrError)(h) =>
                          match \exhaustive\ r3
                          | let s: req.UnexpectedStatus =>
                            h.assert_eq[U16](422, s.status())
                            h.complete(true)
                          | let e: req.RequestError =>
                            h.fail("Expected 422, got " + e.message())
                            h.complete(false)
                          | let _: PullRequestReviewComment =>
                            h.fail("Expected 422, got comment")
                            h.complete(false)
                          end
                        })
                    | let e: req.RequestError =>
                      h.fail("Expected OO update 200, got " + e.message())
                      h.complete(false)
                    end
                  })
              | let e: req.RequestError =>
                h.fail("Expected update 200, got " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestDeletePRReviewCommentChain is UnitTest
  fun name(): String => "pr-review-comments/delete-204-and-404"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48627"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_prrc")?, sslctx)
    let comment = _ReviewCommentTestFixture.comment(base_url, creds)?
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_prrc\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("DELETE /repos/o/r/pulls/comments/301 HTTP/1.1\r\n")
        then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("DELETE /mock/pulls/comments/301 HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("DELETE /repos/o/r/pulls/comments/999 HTTP/1.1\r\n")
        then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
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
        {()(h, base_url, creds, comment) =>
          DeletePullRequestReviewComment._apply_at(
            base_url, "o", "r", 301, creds)
            .next[None]({(r1: req.DeletedOrError)(h, base_url, creds, comment)
            =>
              match \exhaustive\ r1
              | req.Deleted =>
                comment.delete().next[None]({(r2: req.DeletedOrError)(h,
                  base_url, creds)
                =>
                  match \exhaustive\ r2
                  | req.Deleted =>
                    DeletePullRequestReviewComment._apply_at(
                      base_url, "o", "r", 999, creds)
                      .next[None]({(r3: req.DeletedOrError)(h) =>
                        match \exhaustive\ r3
                        | let s: req.UnexpectedStatus =>
                          h.assert_eq[U16](404, s.status())
                          h.complete(true)
                        | let e: req.RequestError =>
                          h.fail("Expected 404, got " + e.message())
                          h.complete(false)
                        | req.Deleted =>
                          h.fail("Expected 404, got Deleted")
                          h.complete(false)
                        end
                      })
                  | let e: req.RequestError =>
                    h.fail("Expected OO delete 204, got " + e.message())
                    h.complete(false)
                  end
                })
              | let e: req.RequestError =>
                h.fail("Expected delete 204, got " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestReviewCommentListQueryParams is UnitTest
  fun name(): String => "pr-review-comments/list-query-params"

  fun ref apply(h: TestHelper) ? =>
    let created: PullRequestReviewCommentSort = SortByCreated
    let updated: PullRequestReviewCommentSort = SortByUpdated
    let size = MakePerPage(15) as PerPage
    h.assert_eq[String](
      "?sort=created&direction=asc",
      _ReviewCommentListQueryParams(created, SortAscending, "", None))
    h.assert_eq[String](
      "?sort=created&direction=asc&per_page=15",
      _ReviewCommentListQueryParams(created, SortAscending, "", size))
    h.assert_eq[String](
      "?sort=updated&direction=desc&since=2026-01-01T00%3A00%3A00Z",
      _ReviewCommentListQueryParams(
        updated, SortDescending, "2026-01-01T00:00:00Z", None))
    h.assert_eq[String](
      "?sort=updated&direction=desc&since=2026-01-01T00%3A00%3A00Z&per_page=15",
      _ReviewCommentListQueryParams(
        updated, SortDescending, "2026-01-01T00:00:00Z", size))

class \nodoc\ _TestReviewCommentCreateBody is UnitTest
  fun name(): String => "pr-review-comments/create-body"

  fun ref apply(h: TestHelper) ? =>
    let line_json: String =
      _ReviewCommentCreateBody("b", "c", "p.pony", LineComment(12))
    let line_nav = JSONNav(JSONParser.parse(line_json) as JSONValue)
    h.assert_eq[String]("b", line_nav("body").as_string()?)
    h.assert_eq[String]("c", line_nav("commit_id").as_string()?)
    h.assert_eq[String]("p.pony", line_nav("path").as_string()?)
    h.assert_eq[I64](12, line_nav("line").as_i64()?)
    h.assert_eq[String]("RIGHT", line_nav("side").as_string()?)
    h.assert_true(_JSONAbsentOrNull(line_nav("start_line")))
    h.assert_true(_JSONAbsentOrNull(line_nav("subject_type")))

    let range_json: String =
      _ReviewCommentCreateBody("b", "c", "p.pony", MultiLineComment(5, 9))
    let range_nav = JSONNav(JSONParser.parse(range_json) as JSONValue)
    h.assert_eq[String]("RIGHT", range_nav("side").as_string()?)
    h.assert_eq[String]("RIGHT", range_nav("start_side").as_string()?)

    let ml_json: String =
      _ReviewCommentCreateBody(
        "b",
        "c",
        "p.pony",
        MultiLineComment(5, 9, DiffSideLeft, DiffSideRight))
    let ml_nav = JSONNav(JSONParser.parse(ml_json) as JSONValue)
    h.assert_eq[I64](5, ml_nav("start_line").as_i64()?)
    h.assert_eq[I64](9, ml_nav("line").as_i64()?)
    h.assert_eq[String]("LEFT", ml_nav("side").as_string()?)
    h.assert_eq[String]("RIGHT", ml_nav("start_side").as_string()?)

    let file_json: String =
      _ReviewCommentCreateBody("b", "c", "p.pony", FileComment)
    let file_nav = JSONNav(JSONParser.parse(file_json) as JSONValue)
    h.assert_eq[String]("file", file_nav("subject_type").as_string()?)
    h.assert_true(_JSONAbsentOrNull(file_nav("line")))
    h.assert_true(_JSONAbsentOrNull(file_nav("side")))

class \nodoc\ _TestReviewCommentURLValidBoundaries is UnitTest
  fun name(): String => "pr-review-comments/url-valid-boundaries"

  fun ref apply(h: TestHelper) =>
    let base = "https://api.github.com"
    let cases: Array[(String, String)] val =
      [(".hidden", "repo.git"); ("a..b", "foo."); ("...", "bar..baz")]
    for (owner, repo) in cases.values() do
      let exp_repo: String =
        base + "/repos/" + owner + "/" + repo + "/pulls/comments"
      match \exhaustive\ _ReviewCommentURL.repo_list_url(base, owner, repo)
      | let u: String => h.assert_eq[String](exp_repo, u)
      | let e: req.InvalidURL => h.fail("repo_list_url: " + e.message())
      end
      let exp_pr: String =
        base + "/repos/" + owner + "/" + repo + "/pulls/7/comments"
      match \exhaustive\ _ReviewCommentURL.pr_list_url(base, owner, repo, 7)
      | let u: String => h.assert_eq[String](exp_pr, u)
      | let e: req.InvalidURL => h.fail("pr_list_url: " + e.message())
      end
      let exp_item: String =
        base + "/repos/" + owner + "/" + repo + "/pulls/comments/301"
      match \exhaustive\ _ReviewCommentURL.item_url(base, owner, repo, 301)
      | let u: String => h.assert_eq[String](exp_item, u)
      | let e: req.InvalidURL => h.fail("item_url: " + e.message())
      end
      let exp_reply: String =
        base + "/repos/" + owner + "/" + repo + "/pulls/7/comments/301/replies"
      match \exhaustive\
        _ReviewCommentURL.reply_url(base, owner, repo, 7, 301)
      | let u: String => h.assert_eq[String](exp_reply, u)
      | let e: req.InvalidURL => h.fail("reply_url: " + e.message())
      end
    end
