use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CheckRunTests
  fun tests(test: PonyTest) =>
    test(_TestCheckRunFields)
    test(_TestCheckRunPage)
    test(_TestCheckRunsPrevious)
    test(_TestInvalidPathSegmentError[CheckRun](
      "check-runs/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CheckRunOrError] =>
        GetCheckRun._apply_at("https://example.invalid", ".", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRun]](
      "check-runs/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          "https://example.invalid", "o", "..", "abc", creds)
      } val))
    test(_TestInvalidWriteTemplate[CheckRun](
      "check-runs/template",
      {(creds: req.Credentials): Promise[CheckRunOrError] =>
        GetCheckRun._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    let msg = "Expected a repository URL without a query or fragment"
    test(_TestInvalidPathSegmentError[CheckRun](
      "check-runs/fragment",
      msg,
      {(creds: req.Credentials): Promise[CheckRunOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/#", creds)?
            .get_check_run(7)
        else
          Promise[CheckRunOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRun]](
      "check-runs/ref",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          "https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRun]](
      "check-runs/commit-query",
      "Expected a commit URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x")
            .update("url", "https://example.invalid/commit?")
          CommitJSONConverter(JSONNav(obj), "", creds)?
            .get_check_runs()
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRun]](
      "check-runs/commit-fragment",
      "Expected a commit URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x")
            .update("url", "https://example.invalid/commit#")
          CommitSummaryJSONConverter(JSONNav(obj), creds)?
            .get_check_runs()
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestFollowsNextPage[CheckRun](
      "check-runs/follows-next-page",
      "48870",
      page(data("one")),
      page(data("two")),
      "one",
      "two",
      {(check: CheckRun): String => check.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "o", "r", "abc", creds where filter = AllCheckRuns)
      } val where authenticated = true))
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[CheckRun]](
        "suite-runs/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[CheckRun] | req.RequestError)]
        =>
          GetCheckSuiteRuns._apply_at("https://x", owner, repo, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[CheckRun]](
      "suite-runs/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCheckSuiteRuns._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[CheckRun]](
        "suite-runs/" + name,
        msg,
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[CheckRun] | req.RequestError)]
        =>
          try
            _WorkflowDispatchTests.repo("https://x" + suffix, creds)?
              .get_check_suite_runs(7)
          else
            Promise[(PaginatedList[CheckRun] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestFollowsNextPage[CheckRun](
      "suite-runs/follows-next-page",
      "52304",
      page(data("one")),
      page(data("two")),
      "one",
      "two",
      {(check: CheckRun): String => check.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCheckSuiteRuns._apply_at(
          base_url, "o", "r", 141965046867, creds where filter = AllCheckRuns)
      } val where authenticated = true))
    test(_TestCheckRun("48871", 200))
    test(_TestCheckRun("48872", 404))
    test(_TestCheckRun("48873", 200 where malformed = true))

  fun page(check: JSONObject): String =>
    JSONObject
      .update("total_count", I64(2))
      .update("check_runs", JSONArray.push(check))
      .print()

  fun data(name: String): JSONObject =>
    JSONObject
      .update("id", I64(160484877392))
      .update("name", name)
      .update("head_sha", "sha")
      .update("url", "api")
      .update("status", "queued")
      .update("conclusion", None)
      .update("started_at", None)
      .update("completed_at", None)
      .update("html_url", None)
      .update("details_url", None)
      .update("app", None)
      .update("check_suite", None)

class \nodoc\ _TestCheckRunFields is UnitTest
  fun name(): String => "check-runs/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _CheckRunTests.data("test")
    let converter = CheckRunJSONConverter
    let creds = _TestDummyCredentials(h)
    let check = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](160484877392, check.id)
    h.assert_eq[String]("test", check.name)
    h.assert_eq[String]("sha", check.head_sha)
    h.assert_eq[String]("api", check.url)
    h.assert_eq[String]("queued", check.status)
    h.assert_true(check.conclusion is None)
    h.assert_true(check.started_at is None)
    h.assert_true(check.completed_at is None)
    h.assert_true(check.html_url is None)
    h.assert_true(check.details_url is None)
    h.assert_true(check.app_id is None)
    h.assert_true(check.check_suite_id is None)
    let full = obj
      .update("status", "future_status")
      .update("conclusion", "future_result")
      .update("started_at", "start")
      .update("completed_at", "done")
      .update("html_url", "web")
      .update("details_url", "details")
      .update("app", JSONObject.update("id", I64(123)))
      .update("check_suite", JSONObject.update("id", I64(140310229895)))
    let extra = converter(JSONNav(full), creds)?
    h.assert_eq[String]("future_status", extra.status)
    h.assert_eq[String]("future_result", extra.conclusion as String)
    h.assert_eq[String]("start", extra.started_at as String)
    h.assert_eq[String]("done", extra.completed_at as String)
    h.assert_eq[String]("web", extra.html_url as String)
    h.assert_eq[String]("details", extra.details_url as String)
    h.assert_eq[I64](123, extra.app_id as I64)
    h.assert_eq[I64](140310229895, extra.check_suite_id as I64)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "id"; "name"; "head_sha"; "url"; "status"; "conclusion"
        "started_at"; "completed_at"; "html_url"; "details_url"; "app"
        "check_suite" ])
    let bad = JSONObject.update("id", "123")
    let nul = JSONObject.update("id", None)
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("id", None); ("name", None); ("head_sha", None); ("url", None)
        ("status", None); ("id", "1"); ("name", false); ("head_sha", false)
        ("url", false); ("status", false); ("conclusion", false)
        ("started_at", false); ("completed_at", false); ("html_url", false)
        ("details_url", false); ("app", false); ("check_suite", false)
        ("app", JSONObject); ("app", nul); ("app", bad)
        ("check_suite", JSONObject); ("check_suite", nul); ("check_suite", bad)
      ])

class \nodoc\ _TestCheckRunPage is UnitTest
  fun name(): String => "check-runs/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("check_runs", JSONArray)
    let convert = _NamedArrayPage[CheckRun]("check_runs", CheckRunJSONConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    let checks = JSONArray.push(_CheckRunTests.data("first"))
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("check_runs", None)
        obj.update("check_runs", JSONObject)
        obj.update("check_runs", checks.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed check run page to fail conversion")
      end
    end

class \nodoc\ iso _TestCheckRun is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "check-runs/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        let path = "/repos/o/r/check-runs/"
        if not request.at("GET " + path + "160484877392 HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _CheckRunTests.data("running")
        let body =
          if malformed then obj.update("conclusion", false).print()
          else obj.print()
          end
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + consume body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, malformed) =>
          GetCheckRun._apply_at(url, "o", "r", 160484877392, creds)
            .next[None]({(result: CheckRunOrError) =>
              match result
              | let v: CheckRun
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("running", v.name)
                h.assert_eq[I64](160484877392, v.id)
                h.assert_true(v.conclusion is None)
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status == 404 =>
                _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRunsPrevious is UnitTest
  fun name(): String => "check-runs/previous"

  fun ref apply(h: TestHelper) ? =>
    let checks = JSONArray
      .push(_CheckRunTests.data("first"))
      .push(_CheckRunTests.data("second").update("id", I64(2)))
    let page =
      _NamedArrayPage[CheckRun]("check_runs", CheckRunJSONConverter)(
        JSONNav(JSONObject.update("check_runs", checks)),
        "</previous>; rel=\"prev\"",
        _TestDummyCredentials(h))?
    h.assert_eq[USize](2, page.results.size())
    h.assert_eq[String]("first", page.results(0)?.name)
    h.assert_eq[String]("second", page.results(1)?.name)
    h.assert_true(page.next_page() is None)
    h.long_test(2_000_000_000)
    match page.prev_page()
    | let p: Promise[(PaginatedList[CheckRun] | req.RequestError)] =>
      p.next[None]({(result: (PaginatedList[CheckRun] | req.RequestError)) =>
        match result
        | let _: req.InvalidURL => h.complete(true)
        else h.complete(false)
        end
      })
    else h.complete(false)
    end
