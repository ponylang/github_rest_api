use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ReviewWriteTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidWriteTemplate[PullRequestReview](
      "review-write/invalid-template/create",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        CreatePullRequestReview._apply_at(
          "https://bad{", "o", "r", 7, ApproveReview, creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequestReview](
      "review-write/invalid-template/submit",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        SubmitPullRequestReview._apply_at(
          "https://bad{", "o", "r", 7, 401, ApproveReview, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/invalid-owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        CreatePullRequestReview._apply_at(
          "https://example.invalid", "..", "r", 7, ApproveReview, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/invalid-repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        SubmitPullRequestReview._apply_at(
          "https://example.invalid", "o", ".", 7, 401, ApproveReview, creds)
      } val))

    test(_TestInvalidWriteTemplate[PullRequestReview](
      "review-write/update/template",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        UpdatePullRequestReview._apply_at(
          "https://bad{", "o", "r", 7, 401, "text", creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/update/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        UpdatePullRequestReview._apply_at(
          "https://example.invalid", "..", "r", 7, 401, "text", creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/update/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        UpdatePullRequestReview._apply_at(
          "https://example.invalid", "o", ".", 7, 401, "text", creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PullRequestReview](
        "review-write/update/" + label,
        "Expected a review URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[PullRequestReviewOrError] =>
          try
            _ReviewFixture.review("https://example.invalid" + suffix, creds)?
              .update("text")
          else
            Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

    let review: String = _ReviewFixture("server").print()
    let update =
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        UpdatePullRequestReview._apply_at(url, "o", "r", 7, 401, "text", creds)
      } val
    let update_oo =
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(url, creds)?.update("text")
        else
          Promise[PullRequestReviewOrError]
            .> apply(req.InvalidURL("Could not construct review fixture"))
        end
      } val
    for (label, call, ok, bad, invalid) in
      [ ("functional", update, "51005", "51006", "51007")
        ("oo", update_oo, "51008", "51009", "51010") ].values()
    do
      let prefix = "update/" + label
      test(_TestReviewWrite(prefix + "/200", ok, "200 OK", review, call))
      test(_TestReviewWrite(
        prefix + "/200/malformed",
        bad,
        "200 OK",
        _ReviewFixture("x").update("user", None).print(),
        call,
        req.ConversionFailed))
      test(_TestReviewWrite(
        prefix + "/422",
        invalid,
        "422 Unprocessable Entity",
        "invalid",
        call,
        req.UnexpectedStatus(422, "invalid")))
    end
    _dismiss_tests(test)
    _delete_tests(test)
    test(_TestReviewWrite(
      "create-redirect",
      "48680",
      "200 OK",
      review,
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(url, creds)?.create_review(
            RequestReviewChanges("fix"), "abc")
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val where redirect = true))
    test(_TestReviewWrite(
      "submit",
      "48681",
      "200 OK",
      review,
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        try
          let pending = _ReviewFixture("pending")
            .update("state", "PENDING")
            .update("submitted_at", None)
            .update("pull_request_url", url + "/mock/pulls/7")
          PullRequestReviewJSONConverter(JSONNav(pending), creds)?
            .submit(RequestReviewChanges("fix"))
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val))
    let send_review =
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        CreatePullRequestReview._apply_at(
          url, "o", "r", 7, ApproveReview, creds)
      } val
    test(_TestReviewWrite(
      "unexpected-201",
      "48682",
      "201 Created",
      review,
      send_review,
      req.UnexpectedStatus(201, review)))
    test(_TestReviewWrite(
      "validation",
      "48683",
      "422 Unprocessable Entity",
      "invalid",
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        SubmitPullRequestReview._apply_at(
          url, "o", "r", 7, 401, ApproveReview, creds)
      } val,
      req.UnexpectedStatus(422, "invalid")))
    test(_TestReviewWrite(
      "conversion",
      "48684",
      "200 OK",
      _ReviewFixture("x").update("user", None).print(),
      send_review,
      req.ConversionFailed))
    test(_TestReviewWrite(
      "legacy-post-rejects-200",
      "48685",
      "200 OK",
      review,
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        let p = Promise[PullRequestReviewOrError]
        let r =
          req.ResultReceiver[PullRequestReview](
            p, PullRequestReviewJSONConverter)
        req.JSONRequester.post(creds, url + "/post", "{}", r)
        p
      } val,
      req.UnexpectedStatus(200, review)))

  fun _dismiss_tests(test: PonyTest) =>
    test(_TestInvalidWriteTemplate[PullRequestReview](
      "review-write/dismiss/template",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        DismissPullRequestReview._apply_at(
          "https://bad{", "o", "r", 7, 401, "why", creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/dismiss/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        DismissPullRequestReview._apply_at(
          "https://example.invalid", "..", "r", 7, 401, "why", creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/dismiss/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        DismissPullRequestReview._apply_at(
          "https://example.invalid", "o", ".", 7, 401, "why", creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PullRequestReview](
        "review-write/dismiss/" + label,
        "Expected a review URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[PullRequestReviewOrError] =>
          try
            _ReviewFixture.review("https://example.invalid" + suffix, creds)?
              .dismiss("why")
          else
            Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

    let dismiss =
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        DismissPullRequestReview._apply_at(url, "o", "r", 7, 401, "why", creds)
      } val
    let dismiss_oo =
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(url, creds)?.dismiss("why")
        else
          Promise[PullRequestReviewOrError]
            .> apply(req.InvalidURL("Could not construct review fixture"))
        end
      } val
    let dismissed: String = _ReviewFixture("server")
      .update("state", "DISMISSED")
      .print()
    for (label, call, ok, bad, missing, invalid) in
      [ ("functional", dismiss, "51305", "51306", "51307", "51308")
        ("oo", dismiss_oo, "51309", "51310", "51311", "51312") ].values()
    do
      let prefix = "dismiss/" + label
      test(_TestReviewWrite(
        prefix + "/200", ok, "200 OK", dismissed, call
        where state = "DISMISSED"))
      test(_TestReviewWrite(
        prefix + "/200/malformed",
        bad,
        "200 OK",
        _ReviewFixture("x").update("user", None).print(),
        call,
        req.ConversionFailed))
      test(_TestReviewWrite(
        prefix + "/404",
        missing,
        "404 Not Found",
        "missing",
        call,
        req.UnexpectedStatus(404, "missing")))
      test(_TestReviewWrite(
        prefix + "/422",
        invalid,
        "422 Unprocessable Entity",
        "invalid",
        call,
        req.UnexpectedStatus(422, "invalid")))
    end

  fun _delete_tests(test: PonyTest) =>
    test(_TestInvalidWriteTemplate[PullRequestReview](
      "review-write/delete/template",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        DeletePendingPullRequestReview._apply_at(
          "https://bad{", "o", "r", 7, 401, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/delete/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        DeletePendingPullRequestReview._apply_at(
          "https://example.invalid", "..", "r", 7, 401, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestReview](
      "review-write/delete/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestReviewOrError] =>
        DeletePendingPullRequestReview._apply_at(
          "https://example.invalid", "o", ".", 7, 401, creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PullRequestReview](
        "review-write/delete/" + label,
        "Expected a review URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[PullRequestReviewOrError] =>
          try
            _ReviewFixture.review("https://example.invalid" + suffix, creds)?
              .delete()
          else
            Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

    let discard =
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        DeletePendingPullRequestReview._apply_at(url, "o", "r", 7, 401, creds)
      } val
    let discard_oo =
      {(url: String, creds: req.Credentials): Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(url, creds)?.delete()
        else
          Promise[PullRequestReviewOrError]
            .> apply(req.InvalidURL("Could not construct review fixture"))
        end
      } val
    let pending: String = _ReviewFixture("server")
      .update("state", "PENDING")
      .remove("submitted_at")
      .print()
    for (label, call, ok, bad, missing, invalid) in
      [ ("functional", discard, "51102", "51103", "51104", "51105")
        ("oo", discard_oo, "51106", "51107", "51108", "51109") ].values()
    do
      let prefix = "delete/" + label
      test(_TestReviewWrite(
        prefix + "/200", ok, "200 OK", pending, call where deleted = true))
      test(_TestReviewWrite(
        prefix + "/200/malformed",
        bad,
        "200 OK",
        _ReviewFixture("x").update("user", None).print(),
        call,
        req.ConversionFailed))
      test(_TestReviewWrite(
        prefix + "/404",
        missing,
        "404 Not Found",
        "missing",
        call,
        req.UnexpectedStatus(404, "missing")))
      test(_TestReviewWrite(
        prefix + "/422",
        invalid,
        "422 Unprocessable Entity",
        "invalid",
        call,
        req.UnexpectedStatus(422, "invalid")))
    end

class \nodoc\ iso _TestReviewWrite is UnitTest
  let _name: String
  let _port: String
  let _response: String
  let _call: {(String, req.Credentials): Promise[PullRequestReviewOrError]} val
  let _expected: (req.RequestError | None)
  let _redirect: Bool
  let _deleted: Bool
  let _state: (String | None)

  new iso create(
    name': String,
    port: String,
    status: String,
    body: String,
    call: {(String, req.Credentials): Promise[PullRequestReviewOrError]} val,
    expected: (req.RequestError | None) = None,
    redirect: Bool = false,
    deleted: Bool = false,
    state: (String | None) = None)
  =>
    _name = "review-write/" + name'
    _port = port
    _response = "HTTP/1.1 " + status + "\r\nContent-Length: " +
      body.size().string() + "\r\n\r\n" + body
    _call = call
    _expected = expected
    _redirect = redirect
    _deleted = deleted
    _state = state

  fun name(): String => _name

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_rev")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let response = _response
    let redirect = _redirect
    let deleted = _deleted
    let responder: _Responder =
      {(request: String)(response, redirect, deleted, h): String =>
        if deleted then
          h.assert_eq[String]("", _TestRequestBody(request))
        end
        if not redirect then return response end
        if request.at("POST /mock/pulls/7/reviews HTTP/1.1\r\n") then
          "HTTP/1.1 307 Temporary Redirect\r\nLocation: /new\r\n" +
            "Content-Length: 0\r\n\r\n"
        elseif request.at("POST /new HTTP/1.1\r\n") and
          request.contains("\r\nauthorization: Bearer ghp_rev\r\n") and
          _TestWriteBodyMatches(
            request,
            """
            {"event":"REQUEST_CHANGES","body":"fix","commit_id":"abc"}
            """)
        then
          response
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    let call = _call
    let expected = _expected
    let state = _state
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, url, creds, call, expected, deleted, state) =>
          call(url, creds).next[None]({(result: PullRequestReviewOrError) =>
            match (expected, result)
            | (None, let r: PullRequestReview) =>
              h.assert_eq[String]("body_server", r.body)
              match state
              | let value: String => h.assert_eq[String](value, r.state)
              end
              if deleted then
                h.assert_eq[String]("PENDING", r.state)
                h.assert_true(r.submitted_at is None)
              end
            | (let e: req.RequestError, let actual: req.RequestError) =>
              _TestAssertRequestError(h, e, actual)
            | (None, let e: req.RequestError) => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
