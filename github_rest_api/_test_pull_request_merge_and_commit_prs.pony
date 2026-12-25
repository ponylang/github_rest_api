use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _PRMergeTestFixture
  fun pr(base_url: String, number: I64, creds: req.Credentials)
    : PullRequest ?
  =>
    let json =
      _TestPullRequestJSON("x")
        .update("number", number)
        .update("url", base_url + "/repos/o/r/pulls/" + number.string())
    PullRequestJSONConverter(JSONNav(json), creds)?

  fun commit(base_url: String, sha: String, creds: req.Credentials): Commit ? =>
    let json =
      _TestCommitJSON("x")
        .update("sha", sha)
        .update("url", base_url + "/repos/o/r/commits/" + sha)
    CommitJSONConverter(JSONNav(json), "", creds)?

  fun pr_page_item(number: I64, suffix: String): JSONObject =>
    _TestPullRequestJSON(suffix).update("number", number)

primitive \nodoc\ _PullRequestMergeAndCommitPRTests
  fun tests(test: PonyTest) =>
    test(_TestCheckPRMergedStatus(
      "pull-request-merge/merged-204",
      "48439",
      "HTTP/1.1 204 No Content\r\n\r\n",
      true,
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckPullRequestMerged._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestCheckPRMergedStatus(
      "pull-request-merge/not-merged-404",
      "48440",
      "HTTP/1.1 404 Not Found\r\n" +
        "Content-Type: application/json\r\n" +
        "Content-Length: 23\r\n\r\n" +
        "{\"message\":\"Not Found\"}",
      false,
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckPullRequestMerged._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestCheckPRMergedStatus(
      "pull-request-merge/oo-merged-204",
      "48441",
      "HTTP/1.1 204 No Content\r\n\r\n",
      true,
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          _PRMergeTestFixture.pr(base_url, 42, creds)?.is_merged()
        else
          Promise[req.BoolOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestCheckPRMergedStatus(
      "pull-request-merge/oo-not-merged-404",
      "48442",
      "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n",
      false,
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          _PRMergeTestFixture.pr(base_url, 42, creds)?.is_merged()
        else
          Promise[req.BoolOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestCheckPRMergedFollowsRedirect)
    test(_TestCheckPRMergedUnexpectedStatus)
    test(_TestInvalidWriteTemplate[Bool](
      "pull-request-merge/invalid-template",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckPullRequestMerged._apply_at("https://invalid{", "o", "r", 1, creds)
      } val))
    test(_TestCheckPRMergedInvalidPathSegments)
    test(_TestCheckPRMergedValidBoundarySegments)
    test(_TestFollowsNextPage[PullRequest](
      "commit-pull-requests/pagination",
      "48446",
      JSONArray.push(_PRMergeTestFixture.pr_page_item(10, "first")).print(),
      JSONArray.push(_PRMergeTestFixture.pr_page_item(11, "second")).print(),
      "10:ptitle_first:pstate_first",
      "11:ptitle_second:pstate_second",
      {(pr: PullRequest): String =>
        pr.number.string() + ":" + pr.title + ":" + pr.state
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        GetCommitPullRequests._apply_at(base_url, "o", "r", "abc123", creds)
      } val))
    test(_TestFollowsNextPage[PullRequest](
      "commit-pull-requests/oo-pagination",
      "48447",
      JSONArray.push(_PRMergeTestFixture.pr_page_item(20, "first")).print(),
      JSONArray.push(_PRMergeTestFixture.pr_page_item(21, "second")).print(),
      "20:ptitle_first:pstate_first",
      "21:ptitle_second:pstate_second",
      {(pr: PullRequest): String =>
        pr.number.string() + ":" + pr.title + ":" + pr.state
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          _PRMergeTestFixture.commit(base_url, "abc123", creds)?
            .get_pull_requests()
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[PullRequest]](
      "commit-pull-requests/invalid-template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        GetCommitPullRequests._apply_at(
          "https://invalid{", "o", "r", "abc123", creds)
      } val))
    test(_TestCommitPRsInvalidPathSegments)
    test(_TestCommitPRsValidBoundarySegments)
    test(_TestCommitPRsEmptyRepo409)
    test(_TestCommitPRsNullBaseUser)

class \nodoc\ iso _TestCheckPRMergedStatus is UnitTest
  let _name: String
  let _port: String
  let _response: String
  let _expected: Bool
  let _invoke: {(String, req.Credentials): Promise[req.BoolOrError]} val

  new iso create(
    name': String,
    port: String,
    response: String,
    expected: Bool,
    invoke: {(String, req.Credentials): Promise[req.BoolOrError]} val)
  =>
    _name = name'
    _port = port
    _response = response
    _expected = expected
    _invoke = invoke

  fun name(): String => _name

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let base_url = _TestURL(_TestHost(), _port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_merge")?, sslctx)
    let response = _response
    let expected = _expected
    let invoke = _invoke
    let responder: _Responder =
      {(request: String)(response): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_merge\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /repos/o/r/pulls/42/merge HTTP/1.1\r\n") then
          response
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
        {()(h, base_url, creds, expected, invoke) =>
          invoke(base_url, creds)
            .next[None](_PRMergeAssertions~expect_bool(h, expected))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _PRMergeAssertions
  fun expect_bool(h: TestHelper, expected: Bool, result: req.BoolOrError) =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_eq[Bool](expected, ok)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Bool, got: " + e.message())
      h.complete(false)
    end

  fun expect_unexpected_status(
    h: TestHelper,
    expected: U16,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](expected, s.status())
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus, got: " + e.message())
      h.complete(false)
    | let b: Bool =>
      h.fail("Expected UnexpectedStatus, got Bool: " + b.string())
      h.complete(false)
    end

  fun expect_pr_unexpected_status(
    h: TestHelper,
    expected: U16,
    result: (PaginatedList[PullRequest] | req.RequestError))
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](expected, s.status())
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus, got: " + e.message())
      h.complete(false)
    | let _: PaginatedList[PullRequest] =>
      h.fail("Expected UnexpectedStatus, got PaginatedList")
      h.complete(false)
    end

  fun expect_pr_conversion_failed(
    h: TestHelper,
    result: (PaginatedList[PullRequest] | req.RequestError))
  =>
    match \exhaustive\ result
    | req.ConversionFailed =>
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected ConversionFailed, got: " + e.message())
      h.complete(false)
    | let _: PaginatedList[PullRequest] =>
      h.fail("Expected ConversionFailed, got PaginatedList")
      h.complete(false)
    end

class \nodoc\ _TestCheckPRMergedFollowsRedirect is UnitTest
  fun name(): String => "pull-request-merge/follows-same-origin-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48443"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if request.at("GET /repos/old/r/pulls/42/merge HTTP/1.1\r\n") then
          "HTTP/1.1 301 Moved Permanently\r\nLocation: " + base_url +
            "/repos/new/r/pulls/42/merge\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /repos/new/r/pulls/42/merge HTTP/1.1\r\n") then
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
        {()(h, base_url, creds) =>
          CheckPullRequestMerged._apply_at(base_url, "old", "r", 42, creds)
            .next[None](_PRMergeAssertions~expect_bool(h, true))
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckPRMergedUnexpectedStatus is UnitTest
  fun name(): String => "pull-request-merge/unexpected-status-500"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48444"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 500 Internal Server Error\r\nContent-Length: 0\r\n\r\n"
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          CheckPullRequestMerged._apply_at(base_url, "o", "r", 42, creds)
            .next[None](_PRMergeAssertions~expect_unexpected_status(h, 500))
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckPRMergedInvalidPathSegments is UnitTest
  fun name(): String => "pull-request-merge/invalid-path-segments"

  fun ref apply(h: TestHelper) =>
    let cases: Array[(String, String, String)] val =
      [ ("", "r", "Owner cannot be empty, \".\", or \"..\"")
        (".", "r", "Owner cannot be empty, \".\", or \"..\"")
        ("..", "r", "Owner cannot be empty, \".\", or \"..\"")
        ("o", "", "Repository cannot be empty, \".\", or \"..\"")
        ("o", ".", "Repository cannot be empty, \".\", or \"..\"")
        ("o", "..", "Repository cannot be empty, \".\", or \"..\"") ]
    h.long_test(2_000_000_000)
    _CheckPRMergedInvalidChain.run(h, _TestDummyCredentials(h), cases, 0)

primitive \nodoc\ _CheckPRMergedInvalidChain
  fun run(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String)] val,
    idx: USize)
  =>
    try
      (let owner, let repo, let expected) = cases(idx)?
      CheckPullRequestMerged._apply_at(
        "https://example.invalid", owner, repo, 42, creds)
        .next[None](this~_after(h, creds, cases, idx, expected))
    else
      h.complete(true)
    end

  fun _after(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String)] val,
    idx: USize,
    expected: String,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let e: req.InvalidURL =>
      h.assert_eq[String](expected, e.message())
      run(h, creds, cases, idx + 1)
    | let e: req.RequestError =>
      h.fail("Expected InvalidURL, got: " + e.message())
      h.complete(false)
    | let b: Bool =>
      h.fail("Expected InvalidURL, got Bool: " + b.string())
      h.complete(false)
    end

class \nodoc\ _TestCheckPRMergedValidBoundarySegments is UnitTest
  fun name(): String => "pull-request-merge/valid-boundary-segments"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48445"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let responder: _Responder =
      {(request: String): String =>
        if request.at("GET /repos/a..b/.hidden/pulls/42/merge HTTP/1.1\r\n") or
          request.at("GET /repos/a./.../pulls/42/merge HTTP/1.1\r\n")
        then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    let pairs: Array[(String, String)] val =
      [ ("a..b", ".hidden")
        ("a.", "...") ]
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds, pairs) =>
          _CheckPRMergedBoundaryChain.run(h, base_url, creds, pairs, 0)
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _CheckPRMergedBoundaryChain
  fun run(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    pairs: Array[(String, String)] val,
    idx: USize)
  =>
    try
      (let owner, let repo) = pairs(idx)?
      CheckPullRequestMerged._apply_at(base_url, owner, repo, 42, creds)
        .next[None](this~_after(h, base_url, creds, pairs, idx))
    else
      h.complete(true)
    end

  fun _after(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    pairs: Array[(String, String)] val,
    idx: USize,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_true(ok)
      run(h, base_url, creds, pairs, idx + 1)
    | let e: req.RequestError =>
      h.fail("Expected true for valid boundary segment, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestCommitPRsInvalidPathSegments is UnitTest
  fun name(): String => "commit-pull-requests/invalid-path-segments"

  fun ref apply(h: TestHelper) =>
    let cases: Array[(String, String, String, String)] val =
      [ ("", "r", "abc", "Owner cannot be empty, \".\", or \"..\"")
        (".", "r", "abc", "Owner cannot be empty, \".\", or \"..\"")
        ("..", "r", "abc", "Owner cannot be empty, \".\", or \"..\"")
        ("o", "", "abc", "Repository cannot be empty, \".\", or \"..\"")
        ("o", ".", "abc", "Repository cannot be empty, \".\", or \"..\"")
        ("o", "..", "abc", "Repository cannot be empty, \".\", or \"..\"")
        ("o", "r", "", "Commit SHA cannot be empty, \".\", or \"..\"")
        ("o", "r", ".", "Commit SHA cannot be empty, \".\", or \"..\"")
        ("o", "r", "..", "Commit SHA cannot be empty, \".\", or \"..\"") ]
    h.long_test(2_000_000_000)
    _CommitPRsInvalidChain.run(h, _TestDummyCredentials(h), cases, 0)

primitive \nodoc\ _CommitPRsInvalidChain
  fun run(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String, String)] val,
    idx: USize)
  =>
    try
      (let owner, let repo, let sha, let expected) = cases(idx)?
      GetCommitPullRequests._apply_at(
        "https://example.invalid", owner, repo, sha, creds)
        .next[None](this~_after(h, creds, cases, idx, expected))
    else
      h.complete(true)
    end

  fun _after(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String, String)] val,
    idx: USize,
    expected: String,
    result: (PaginatedList[PullRequest] | req.RequestError))
  =>
    match \exhaustive\ result
    | let e: req.InvalidURL =>
      h.assert_eq[String](expected, e.message())
      run(h, creds, cases, idx + 1)
    | let e: req.RequestError =>
      h.fail("Expected InvalidURL, got: " + e.message())
      h.complete(false)
    | let _: PaginatedList[PullRequest] =>
      h.fail("Expected InvalidURL, got PaginatedList")
      h.complete(false)
    end

class \nodoc\ _TestCommitPRsValidBoundarySegments is UnitTest
  fun name(): String => "commit-pull-requests/valid-boundary-segments"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48448"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let body: String =
      JSONArray.push(_PRMergeTestFixture.pr_page_item(7, "b")).print()
    let responder: _Responder =
      {(request: String)(body): String =>
        if request.at(
          "GET /repos/a..b/.repo/commits/v1.0..v2.0/pulls HTTP/1.1\r\n") or
          request.at("GET /repos/a./.../commits/a..b/pulls HTTP/1.1\r\n")
        then
          "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
            "\r\n\r\n" + body
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    let triples: Array[(String, String, String)] val =
      [ ("a..b", ".repo", "v1.0..v2.0")
        ("a.", "...", "a..b") ]
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds, triples) =>
          _CommitPRsBoundaryChain.run(h, base_url, creds, triples, 0)
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _CommitPRsBoundaryChain
  fun run(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    triples: Array[(String, String, String)] val,
    idx: USize)
  =>
    try
      (let owner, let repo, let sha) = triples(idx)?
      GetCommitPullRequests._apply_at(base_url, owner, repo, sha, creds)
        .next[None](this~_after(h, base_url, creds, triples, idx))
    else
      h.complete(true)
    end

  fun _after(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    triples: Array[(String, String, String)] val,
    idx: USize,
    result: (PaginatedList[PullRequest] | req.RequestError))
  =>
    match \exhaustive\ result
    | let page: PaginatedList[PullRequest] =>
      h.assert_eq[USize](1, page.results.size())
      try
        h.assert_eq[I64](7, page.results(0)?.number)
      else
        h.fail("Missing pull request in page")
        h.complete(false)
        return
      end
      run(h, base_url, creds, triples, idx + 1)
    | let e: req.RequestError =>
      h.fail("Expected page for valid boundary segment, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestCommitPRsEmptyRepo409 is UnitTest
  fun name(): String => "commit-pull-requests/empty-repo-409"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48449"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 409 Conflict\r\nContent-Length: 0\r\n\r\n"
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          GetCommitPullRequests._apply_at(base_url, "o", "r", "abc", creds)
            .next[None](_PRMergeAssertions~expect_pr_unexpected_status(h, 409))
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCommitPRsNullBaseUser is UnitTest
  fun name(): String => "commit-pull-requests/null-base-user-conversion-failed"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48450"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let bad_base = _TestPullRequestBaseJSON("bad").update("user", None)
    let bad_pr = _TestPullRequestJSON("bad").update("base", bad_base)
    let body: String =
      JSONArray.push(_TestPullRequestJSON("ok")).push(bad_pr).print()
    let responder: _Responder =
      {(request: String)(body): String =>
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
          GetCommitPullRequests._apply_at(base_url, "o", "r", "abc", creds)
            .next[None](_PRMergeAssertions~expect_pr_conversion_failed(h))
        } val)
    h.dispose_when_done(listener)
