use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _WorkflowRunTests
  fun tests(test: PonyTest) =>
    test(_TestWorkflowRunFields)
    test(_TestWorkflowRunPage)
    test(_TestWorkflowRunsPrevious)
    test(_TestWorkflowRunAttemptFields)
    test(_TestInvalidPathSegmentError[WorkflowRunAttempt](
      "workflow-run-attempt/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowRunAttemptOrError] =>
        GetWorkflowRunAttempt._apply_at(
          "https://example.invalid", ".", "r", 7, 2, creds)
      } val))
    test(_TestInvalidPathSegmentError[WorkflowRunAttempt](
      "workflow-run-attempt/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowRunAttemptOrError] =>
        GetWorkflowRunAttempt._apply_at(
          "https://example.invalid", "o", "..", 7, 2, creds)
      } val))
    test(_TestInvalidWriteTemplate[WorkflowRunAttempt](
      "workflow-run-attempt/template",
      {(creds: req.Credentials): Promise[WorkflowRunAttemptOrError] =>
        GetWorkflowRunAttempt._apply_at("https://bad{", "o", "r", 7, 2, creds)
      } val))
    let run_msg = "Expected a run URL without a query or fragment"
    test(_TestInvalidPathSegmentError[WorkflowRunAttempt](
      "workflow-run-attempt/fragment",
      run_msg,
      {(creds: req.Credentials): Promise[WorkflowRunAttemptOrError] =>
        try
          _WorkflowArtifactTests.run("https://example.invalid/#", creds)?
            .get_attempt(2)
        else
          Promise[WorkflowRunAttemptOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[WorkflowRunAttempt](
      "workflow-run-attempt/query",
      run_msg,
      {(creds: req.Credentials): Promise[WorkflowRunAttemptOrError] =>
        try
          _WorkflowArtifactTests.run("https://example.invalid/?", creds)?
            .get_attempt(2)
        else
          Promise[WorkflowRunAttemptOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestWorkflowRunAttempt("50902", false, 200))
    test(_TestWorkflowRunAttempt("50903", false, 404))
    test(_TestWorkflowRunAttempt("50904", false, 200, true))
    test(_TestWorkflowRunAttempt("50905", true, 200))
    test(_TestWorkflowRunAttempt("50906", true, 404))
    test(_TestWorkflowRunAttempt("50907", true, 200, true))
    test(_TestInvalidPathSegmentError[WorkflowRun](
      "workflow-runs/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowRunOrError] =>
        GetWorkflowRun._apply_at("https://example.invalid", ".", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowRun]](
      "workflow-runs/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetRepositoryWorkflowRuns._apply_at(
          "https://example.invalid", "o", "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[WorkflowRun](
      "workflow-runs/template",
      {(creds: req.Credentials): Promise[WorkflowRunOrError] =>
        GetWorkflowRun._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    let msg = "Expected a repository URL without a query or fragment"
    test(_TestInvalidPathSegmentError[WorkflowRun](
      "workflow-runs/fragment",
      msg,
      {(creds: req.Credentials): Promise[WorkflowRunOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/#", creds)?
            .get_workflow_run(7)
        else
          Promise[WorkflowRunOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowRun]](
      "workflow-runs/query",
      msg,
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/?", creds)?
            .get_workflow_runs()
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestFollowsNextPage[WorkflowRun](
      "workflow-runs/follows-next-page",
      "48830",
      page(data("one")),
      page(data("two")),
      "one",
      "two",
      {(run: WorkflowRun): String => run.display_title } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetRepositoryWorkflowRuns._apply_at(
          base_url, "o", "r", creds where event = "push")
      } val where authenticated = true))
    test(_TestWorkflowRun("48831", 200))
    test(_TestWorkflowRun("48832", 404))
    test(_TestWorkflowRun("48833", 200 where malformed = true))

  fun page(run: JSONObject): String =>
    JSONObject
      .update("total_count", I64(2))
      .update("workflow_runs", JSONArray.push(run))
      .print()

  fun data(title: String): JSONObject =>
    JSONObject
      .update("id", I64(51896431005))
      .update("workflow_id", I64(11889185))
      .update("run_number", I64(287))
      .update("head_sha", "sha")
      .update("event", "pull_request")
      .update("display_title", title)
      .update("path", ".github/workflows/pr.yml")
      .update("url", "api")
      .update("html_url", "web")
      .update("jobs_url", "jobs")
      .update("created_at", "created")
      .update("updated_at", "updated")
      .update("head_branch", "branch")
      .update("status", "in_progress")
      .update("conclusion", None)

class \nodoc\ _TestWorkflowRunFields is UnitTest
  fun name(): String => "workflow-runs/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _WorkflowRunTests.data("PR title")
    let converter = WorkflowRunJSONConverter
    let creds = _TestDummyCredentials(h)
    let run = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](51896431005, run.id)
    h.assert_eq[I64](11889185, run.workflow_id)
    h.assert_eq[I64](287, run.run_number)
    h.assert_eq[String]("sha", run.head_sha)
    h.assert_eq[String]("pull_request", run.event)
    h.assert_eq[String]("PR title", run.display_title)
    h.assert_eq[String](".github/workflows/pr.yml", run.path)
    h.assert_eq[String]("api", run.url)
    h.assert_eq[String]("web", run.html_url)
    h.assert_eq[String]("jobs", run.jobs_url)
    h.assert_eq[String]("created", run.created_at)
    h.assert_eq[String]("updated", run.updated_at)
    h.assert_eq[String]("branch", run.head_branch as String)
    h.assert_eq[String]("in_progress", run.status as String)
    h.assert_true(run.conclusion is None)
    h.assert_true(run.name is None)
    h.assert_true(run.run_started_at is None)
    h.assert_true(run.run_attempt is None)
    let full = obj
      .update("status", "new_status")
      .update("conclusion", "new_result")
      .update("name", "PR")
      .update("run_started_at", "started")
      .update("run_attempt", I64(2))
    let extra = converter(JSONNav(full), creds)?
    h.assert_eq[String]("new_status", extra.status as String)
    h.assert_eq[String]("new_result", extra.conclusion as String)
    h.assert_eq[String]("PR", extra.name as String)
    h.assert_eq[String]("started", extra.run_started_at as String)
    h.assert_eq[I64](2, extra.run_attempt as I64)
    let nul = obj
      .update("head_branch", None)
      .update("status", None)
      .update("name", None)
      .update("run_started_at", None)
      .update("run_attempt", None)
    let blank = converter(JSONNav(nul), creds)?
    h.assert_true(blank.head_branch is None)
    h.assert_true(blank.status is None)
    h.assert_true(blank.name is None)
    h.assert_true(blank.run_started_at is None)
    h.assert_true(blank.run_attempt is None)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "id"; "workflow_id"; "run_number"; "head_sha"; "event"
        "display_title"; "path"; "url"; "html_url"; "jobs_url"
        "created_at"; "updated_at"; "head_branch"; "status"; "conclusion" ])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("id", None); ("workflow_id", None); ("run_number", None)
        ("head_sha", None); ("event", None); ("display_title", None)
        ("path", None); ("url", None); ("html_url", None)
        ("jobs_url", None); ("created_at", None); ("updated_at", None)
        ("id", "7"); ("workflow_id", "1"); ("run_number", false)
        ("head_sha", false); ("event", false); ("display_title", false)
        ("path", false); ("url", false); ("html_url", false)
        ("jobs_url", false); ("created_at", false); ("updated_at", false)
        ("head_branch", false); ("status", false); ("conclusion", false)
        ("name", false); ("run_started_at", false); ("run_attempt", "2") ])

class \nodoc\ _TestWorkflowRunPage is UnitTest
  fun name(): String => "workflow-runs/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("workflow_runs", JSONArray)
    let convert =
      _NamedArrayPage[WorkflowRun]("workflow_runs", WorkflowRunJSONConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    let runs = JSONArray.push(_WorkflowRunTests.data("first"))
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("workflow_runs", None)
        obj.update("workflow_runs", JSONObject)
        obj.update("workflow_runs", runs.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed workflow run page to fail conversion")
      end
    end

class \nodoc\ iso _TestWorkflowRun is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "workflow-runs/" + _status.string() +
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
        let path = "/repos/o/r/actions/runs/"
        if not request.at("GET " + path + "51896431005 HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _WorkflowRunTests.data("running")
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
          GetWorkflowRun._apply_at(url, "o", "r", 51896431005, creds)
            .next[None]({(result: WorkflowRunOrError) =>
              match result
              | let v: WorkflowRun
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("running", v.display_title)
                h.assert_eq[I64](51896431005, v.id)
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

class \nodoc\ _TestWorkflowRunsPrevious is UnitTest
  fun name(): String => "workflow-runs/previous"

  fun ref apply(h: TestHelper) ? =>
    let runs = JSONArray
      .push(_WorkflowRunTests.data("first"))
      .push(_WorkflowRunTests.data("second").update("id", I64(2)))
    let page =
      _NamedArrayPage[WorkflowRun]("workflow_runs", WorkflowRunJSONConverter)(
        JSONNav(JSONObject.update("workflow_runs", runs)),
        "</previous>; rel=\"prev\"",
        _TestDummyCredentials(h))?
    h.assert_eq[USize](2, page.results.size())
    h.assert_eq[String]("first", page.results(0)?.display_title)
    h.assert_eq[String]("second", page.results(1)?.display_title)
    h.assert_true(page.next_page() is None)
    h.long_test(2_000_000_000)
    match page.prev_page()
    | let p: Promise[(PaginatedList[WorkflowRun] | req.RequestError)] =>
      p.next[None]({(result: (PaginatedList[WorkflowRun] | req.RequestError)) =>
        match result
        | let _: req.InvalidURL => h.complete(true)
        else h.complete(false)
        end
      })
    else h.complete(false)
    end

class \nodoc\ _TestWorkflowRunAttemptFields is UnitTest
  fun name(): String => "workflow-run-attempt/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _WorkflowRunTests.data("PR title")
      .update("name", "build")
      .update("run_started_at", "started")
    let converter = WorkflowRunAttemptJSONConverter(3)
    let creds = _TestDummyCredentials(h)
    let run = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](51896431005, run.id)
    h.assert_eq[I64](11889185, run.workflow_id)
    h.assert_eq[I64](287, run.run_number)
    h.assert_eq[String]("sha", run.head_sha)
    h.assert_eq[String]("pull_request", run.event)
    h.assert_eq[String]("PR title", run.display_title)
    h.assert_eq[String](".github/workflows/pr.yml", run.path)
    h.assert_eq[String]("api", run.url)
    h.assert_eq[String]("web", run.html_url)
    h.assert_eq[String]("created", run.created_at)
    h.assert_eq[String]("updated", run.updated_at)
    h.assert_eq[String]("branch", run.head_branch as String)
    h.assert_eq[String]("in_progress", run.status as String)
    h.assert_true(run.conclusion is None)
    h.assert_eq[String]("build", run.name as String)
    h.assert_eq[String]("started", run.run_started_at as String)
    h.assert_eq[I64](3, run.run_attempt)
    let nul = obj.update("run_attempt", None)
    h.assert_eq[I64](3, converter(JSONNav(nul), creds)?.run_attempt)
    let other = obj.update("run_attempt", I64(4))
    try
      converter(JSONNav(other), creds)?
      h.fail("Accepted a different attempt number")
    end

class \nodoc\ iso _TestWorkflowRunAttempt is UnitTest
  let _port: String
  let _oo: Bool
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    oo: Bool,
    status: U16,
    malformed: Bool = false)
  =>
    _port = port
    _oo = oo
    _status = status
    _malformed = malformed

  fun name(): String =>
    "workflow-run-attempt/" + (if _oo then "oo/" else "functional/" end) +
      _status.string() + if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_user")?, sslctx)
    let base = _TestURL(_TestHost(), _port, "")
    let path = "/repos/o/r/actions/runs/51896431005"
    let url: String val = base + path
    let run = _WorkflowArtifactTests.run(url, creds)?
    let per_page = MakePerPage(9) as PerPage
    let oo = _oo
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        let target: String val = "GET " + path + "/attempts/2"
        let query = if oo then "?per_page=9" else "" end
        if request.at(target + "/jobs" + query + " HTTP/1.1\r\n") then
          let page = _WorkflowJobTests.page(_WorkflowJobTests.data("lint"))
          return "HTTP/1.1 200 OK\r\nContent-Length: " + page.size().string() +
            "\r\n\r\n" + page
        end
        h.assert_true(request.at(target + " HTTP/1.1\r\n"))
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _WorkflowRunTests.data("earlier")
          .update("url", url)
          .update("jobs_url", url + "/jobs")
          .update("status", "completed")
          .update("conclusion", "failure")
          .update("run_attempt", if malformed then "2" else I64(2) end)
        let body = obj.print()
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
        {()(h, oo, status, malformed, url) =>
          let pending =
            if oo then run.get_attempt(2)
            else
              GetWorkflowRunAttempt._apply_at(
                base, "o", "r", 51896431005, 2, creds)
            end
          pending.next[None]({(result: WorkflowRunAttemptOrError) =>
            match result
            | let v: WorkflowRunAttempt if (status == 200) and not malformed =>
              h.assert_eq[I64](51896431005, v.id)
              h.assert_eq[String](url, v.url)
              try
                h.assert_eq[I64](2, v.run_attempt)
                h.assert_eq[String]("failure", v.conclusion as String)
              else
                h.fail("Expected the attempt number and conclusion")
              end
              let jobs = if oo then v.get_jobs(per_page) else v.get_jobs() end
              jobs.next[None](
                {(page: (PaginatedList[WorkflowJob] | req.RequestError)) =>
                  match \exhaustive\ page
                  | let list: PaginatedList[WorkflowJob] =>
                    try
                      h.assert_eq[String]("lint", list.results(0)?.name)
                    else
                      h.fail("Expected a job")
                    end
                  | let e: req.RequestError => h.fail(e.message())
                  end
                  h.complete(true)
                })
              return
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if status == 404 =>
              _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("Expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
