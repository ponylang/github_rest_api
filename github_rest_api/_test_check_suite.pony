use "json"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CheckSuiteTests
  fun tests(test: PonyTest) =>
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
