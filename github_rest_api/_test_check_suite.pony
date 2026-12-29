use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CheckSuiteTests
  fun tests(test: PonyTest) =>
    test(_TestGetCheckSuite("52502", 200))
    test(_TestGetCheckSuite("52503", 404))
    test(_TestGetCheckSuite("52504", 200 where malformed = true))
    for (part, org, project) in
      [("Owner", ".", "r"); ("Repository", "o", "")].values()
    do
      test(_TestInvalidPathSegmentError[CheckSuite](
        "get-check-suite/" + part,
        part + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(org, project): Promise[CheckSuiteOrError] =>
          GetCheckSuite._apply_at("https://x", org, project, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[CheckSuite](
      "get-check-suite/template",
      {(creds: req.Credentials): Promise[CheckSuiteOrError] =>
        GetCheckSuite._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    for (problem, extra) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[CheckSuite](
        "get-check-suite/" + problem,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(extra): Promise[CheckSuiteOrError] =>
          try
            _WorkflowDispatchTests.repo("https://x" + extra, creds)?
              .get_check_suite(7)
          else
            Promise[CheckSuiteOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestCheckSuiteFields)
    test(_TestCheckSuitePage)
    for (name, owner, repo, git_ref) in
      [ ("Owner", "", "r", "sha"); ("Repository", "o", "..", "sha")
        ("Git reference", "o", "r", ".") ].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[CheckSuite]](
        "check-suites/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo, git_ref)
          : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
        =>
          GetCommitCheckSuites._apply_at(
            "https://x", owner, repo, git_ref, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[CheckSuite]](
      "check-suites/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        GetCommitCheckSuites._apply_at("https://bad{", "o", "r", "sha", creds)
      } val))
    for (label, suffix) in [("query", "?"); ("fragment", "#")].values() do
      for summary in [false; true].values() do
        let kind = if summary then "summary/" else "commit/" end
        test(_TestInvalidPathSegmentError[PaginatedList[CheckSuite]](
          "check-suites/" + kind + label,
          "Expected a commit URL without a query or fragment",
          {(creds: req.Credentials)(summary, suffix)
            : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
          =>
            try
              let obj = _TestCommitJSON("x").update("url", "https://x" + suffix)
              if summary then
                CommitSummaryJSONConverter(JSONNav(obj), creds)?
                  .get_check_suites()
              else
                CommitJSONConverter(JSONNav(obj), "", creds)?.get_check_suites()
              end
            else
              Promise[(PaginatedList[CheckSuite] | req.RequestError)]
                .> apply(req.ConversionFailed)
            end
          } val))
      end
    end
    test(_TestFollowsNextPage[CheckSuite](
      "check-suites/follows-next-page",
      "52409",
      page(142037681198),
      page(142037681357),
      "142037681198",
      "142037681357",
      {(suite: CheckSuite): String => suite.id.string() } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        GetCommitCheckSuites._apply_at(base_url, "o", "r", "sha", creds)
      } val where authenticated = true))

  fun page(id: I64): String =>
    JSONObject
      .update("total_count", I64(2))
      .update("check_suites", JSONArray.push(data(id)))
      .print()

  fun data(id: I64): JSONObject =>
    JSONObject
      .update("id", id)
      .update("head_sha", "sha")
      .update("head_branch", None)
      .update("status", None)
      .update("conclusion", None)
      .update("url", None)
      .update("check_runs_url", "runs")
      .update("latest_check_runs_count", I64(3))
      .update("created_at", None)
      .update("updated_at", None)
      .update("app", None)

class \nodoc\ _TestCheckSuiteFields is UnitTest
  fun name(): String => "check-suites/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _CheckSuiteTests.data(142037681198)
    let converter = CheckSuiteJSONConverter
    let creds = _TestDummyCredentials(h)
    let suite = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](142037681198, suite.id)
    h.assert_eq[String]("sha", suite.head_sha)
    h.assert_eq[String]("runs", suite.check_runs_url)
    h.assert_eq[I64](3, suite.latest_check_runs_count)
    h.assert_true(suite.head_branch is None)
    h.assert_true(suite.status is None)
    h.assert_true(suite.conclusion is None)
    h.assert_true(suite.url is None)
    h.assert_true(suite.created_at is None)
    h.assert_true(suite.updated_at is None)
    h.assert_true(suite.app_id is None)
    let full = obj
      .update("head_branch", "branch")
      .update("status", "future_status")
      .update("conclusion", "future_result")
      .update("url", "api")
      .update("created_at", "created")
      .update("updated_at", "updated")
      .update("app", JSONObject.update("id", I64(15368)))
    let extra = converter(JSONNav(full), creds)?
    h.assert_eq[String]("branch", extra.head_branch as String)
    h.assert_eq[String]("future_status", extra.status as String)
    h.assert_eq[String]("future_result", extra.conclusion as String)
    h.assert_eq[String]("api", extra.url as String)
    h.assert_eq[String]("created", extra.created_at as String)
    h.assert_eq[String]("updated", extra.updated_at as String)
    h.assert_eq[I64](15368, extra.app_id as I64)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "id"; "head_sha"; "head_branch"; "status"; "conclusion"; "url"
        "check_runs_url"; "latest_check_runs_count"; "created_at"; "updated_at"
        "app" ])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("id", None); ("head_sha", None); ("check_runs_url", None)
        ("latest_check_runs_count", None); ("id", "1"); ("head_sha", false)
        ("head_branch", false); ("status", false); ("conclusion", false)
        ("url", false); ("check_runs_url", false)
        ("latest_check_runs_count", "3")
        ("created_at", false); ("updated_at", false); ("app", false)
        ("app", JSONObject); ("app", JSONObject.update("id", None))
        ("app", JSONObject.update("id", "123")) ])

class \nodoc\ _TestCheckSuitePage is UnitTest
  fun name(): String => "check-suites/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("check_suites", JSONArray)
    let convert =
      _NamedArrayPage[CheckSuite]("check_suites", CheckSuiteJSONConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    let checks = JSONArray.push(_CheckSuiteTests.data(1))
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("check_suites", None)
        obj.update("check_suites", JSONObject)
        obj.update("check_suites", checks.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed check suite page to fail conversion")
      end
    end

class \nodoc\ iso _TestGetCheckSuite is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "get-check-suite/" + _status.string() +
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
        let path = "/repos/o/r/check-suites/"
        if not request.at("GET " + path + "142037681198 HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _CheckSuiteTests.data(142037681198).update("status", "queued")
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
          GetCheckSuite._apply_at(url, "o", "r", 142037681198, creds)
            .next[None]({(result: CheckSuiteOrError) =>
              match result
              | let v: CheckSuite if (status == 200) and not malformed =>
                let state = try v.status as String else "" end
                h.assert_eq[String]("queued", state)
                h.assert_eq[I64](142037681198, v.id)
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
