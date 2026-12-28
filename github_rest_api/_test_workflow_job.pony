use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _WorkflowJobTests
  fun tests(test: PonyTest) =>
    test(_TestWorkflowJobFields)
    test(_TestWorkflowJobPage)
    test(_TestWorkflowJobsPrevious)
    test(_TestInvalidPathSegmentError[WorkflowJob](
      "workflow-jobs/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowJobOrError] =>
        GetWorkflowJob._apply_at("https://example.invalid", ".", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowJob]](
      "workflow-jobs/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunJobs._apply_at(
          "https://example.invalid", "o", "..", 7, creds)
      } val))
    test(_TestInvalidWriteTemplate[WorkflowJob](
      "workflow-jobs/template",
      {(creds: req.Credentials): Promise[WorkflowJobOrError] =>
        GetWorkflowJob._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    let msg = "Expected a repository URL without a query or fragment"
    test(_TestInvalidPathSegmentError[WorkflowJob](
      "workflow-jobs/fragment",
      msg,
      {(creds: req.Credentials): Promise[WorkflowJobOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/#", creds)?
            .get_workflow_job(7)
        else
          Promise[WorkflowJobOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowJob]](
      "workflow-jobs/query",
      "Expected a jobs URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          _WorkflowJobTests.run("https://example.invalid/?", creds)?.get_jobs()
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowJob]](
      "workflow-jobs/jobs-fragment",
      "Expected a jobs URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          _WorkflowJobTests.run("https://example.invalid/#", creds)?.get_jobs()
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestFollowsNextPage[WorkflowJob](
      "workflow-jobs/follows-next-page",
      "48840",
      page(data("one")),
      page(data("two")),
      "one",
      "two",
      {(job: WorkflowJob): String => job.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunJobs._apply_at(
          base_url, "o", "r", 7, creds where filter = AllWorkflowJobs)
      } val where authenticated = true))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowJob]](
      "workflow-attempt-jobs/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunAttemptJobs._apply_at(
          "https://example.invalid", ".", "r", 7, 2, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowJob]](
      "workflow-attempt-jobs/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunAttemptJobs._apply_at(
          "https://example.invalid", "o", "..", 7, 2, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowJob]](
      "workflow-attempt-jobs/query",
      "Expected a run URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          _WorkflowArtifactTests.run("https://example.invalid/?", creds)?
            .get_attempt_jobs(2)
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowJob]](
      "workflow-attempt-jobs/fragment",
      "Expected a run URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          _WorkflowArtifactTests.run("https://example.invalid/#", creds)?
            .get_attempt_jobs(2)
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[WorkflowJob]](
      "workflow-attempt-jobs/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunAttemptJobs._apply_at(
          "https://bad{", "o", "r", 7, 2, creds)
      } val))
    test(_TestFollowsNextPage[WorkflowJob](
      "workflow-attempt-jobs/next",
      "50804",
      page(data("one")),
      page(data("two")),
      "one",
      "two",
      {(job: WorkflowJob): String => job.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunAttemptJobs._apply_at(
          base_url, "o", "r", 52198914730, 3, creds)
      } val where authenticated = true))
    test(_TestAttemptJobs("50805", 200))
    test(_TestAttemptJobs("50806", 200, true))
    test(_TestAttemptJobs("50807", 404))
    test(_TestWorkflowJob("48841", 200))
    test(_TestWorkflowJob("48842", 404))
    test(_TestWorkflowJob("48843", 200 where malformed = true))

  fun page(job: JSONObject): String =>
    JSONObject
      .update("total_count", I64(2))
      .update("jobs", JSONArray.push(job))
      .print()

  fun run(url: String, creds: req.Credentials): WorkflowRun ? =>
    let obj = _WorkflowRunTests.data("run").update("jobs_url", url)
    WorkflowRunJSONConverter(JSONNav(obj), creds)?

  fun data(name: String): JSONObject =>
    JSONObject
      .update("id", I64(160449565654))
      .update("run_id", I64(51896431005))
      .update("name", name)
      .update("head_sha", "sha")
      .update("url", "api")
      .update("status", "queued")
      .update("created_at", "created")
      .update("started_at", "started")
      .update("workflow_name", None)
      .update("head_branch", None)
      .update("html_url", None)
      .update("completed_at", None)
      .update("conclusion", None)

class \nodoc\ _TestWorkflowJobFields is UnitTest
  fun name(): String => "workflow-jobs/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _WorkflowJobTests.data("Linux")
    let converter = WorkflowJobJSONConverter
    let creds = _TestDummyCredentials(h)
    let job = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](160449565654, job.id)
    h.assert_eq[I64](51896431005, job.run_id)
    h.assert_eq[String]("Linux", job.name)
    h.assert_eq[String]("sha", job.head_sha)
    h.assert_eq[String]("api", job.url)
    h.assert_eq[String]("queued", job.status)
    h.assert_eq[String]("created", job.created_at)
    h.assert_eq[String]("started", job.started_at)
    h.assert_true(job.workflow_name is None)
    h.assert_true(job.head_branch is None)
    h.assert_true(job.html_url is None)
    h.assert_true(job.completed_at is None)
    h.assert_true(job.conclusion is None)
    h.assert_true(job.run_attempt is None)
    h.assert_true(job.steps is None)
    let nul = obj.update("steps", None).update("run_attempt", None)
    let blank = converter(JSONNav(nul), creds)?
    h.assert_true(blank.steps is None)
    h.assert_true(blank.run_attempt is None)
    let empty = converter(JSONNav(obj.update("steps", JSONArray)), creds)?
    h.assert_eq[USize](0, (empty.steps as Array[WorkflowStep] val).size())
    let step = JSONObject
      .update("name", "build")
      .update("number", I64(3))
      .update("status", "new_step_status")
      .update("conclusion", None)
    let first = step
      .update("name", "setup")
      .update("number", I64(1))
      .update("conclusion", "new_step_result")
      .update("started_at", "begin")
      .update("completed_at", "end")
    let last = step
      .update("started_at", None)
      .update("completed_at", None)
    let full = obj
      .update("workflow_name", "CI")
      .update("head_branch", "main")
      .update("html_url", "web")
      .update("completed_at", "done")
      .update("status", "new_status")
      .update("conclusion", "new_result")
      .update("run_attempt", I64(2))
      .update("steps", JSONArray.push(first).push(step).push(last))
    let extra = converter(JSONNav(full), creds)?
    h.assert_eq[String]("CI", extra.workflow_name as String)
    h.assert_eq[String]("main", extra.head_branch as String)
    h.assert_eq[String]("web", extra.html_url as String)
    h.assert_eq[String]("done", extra.completed_at as String)
    h.assert_eq[String]("new_status", extra.status)
    h.assert_eq[String]("new_result", extra.conclusion as String)
    h.assert_eq[I64](2, extra.run_attempt as I64)
    let steps = extra.steps as Array[WorkflowStep] val
    h.assert_eq[USize](3, steps.size())
    h.assert_eq[String]("setup", steps(0)?.name)
    h.assert_eq[I64](1, steps(0)?.number)
    h.assert_eq[String]("new_step_result", steps(0)?.conclusion as String)
    h.assert_eq[String]("begin", steps(0)?.started_at as String)
    h.assert_eq[String]("end", steps(0)?.completed_at as String)
    h.assert_eq[String]("build", steps(1)?.name)
    h.assert_eq[I64](3, steps(1)?.number)
    h.assert_eq[String]("new_step_status", steps(1)?.status)
    h.assert_true(steps(1)?.conclusion is None)
    h.assert_true(steps(1)?.started_at is None)
    h.assert_true(steps(1)?.completed_at is None)
    h.assert_true(steps(2)?.started_at is None)
    h.assert_true(steps(2)?.completed_at is None)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "id"; "run_id"; "name"; "head_sha"; "url"; "status"; "created_at"
        "started_at"; "workflow_name"; "head_branch"; "html_url"
        "completed_at"; "conclusion" ])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("id", None); ("run_id", None); ("name", None); ("head_sha", None)
        ("url", None); ("status", None); ("created_at", None)
        ("started_at", None); ("id", "7"); ("run_id", "1"); ("name", false)
        ("head_sha", false); ("url", false); ("status", false)
        ("created_at", false); ("started_at", false); ("workflow_name", false)
        ("head_branch", false); ("html_url", false); ("completed_at", false)
        ("conclusion", false); ("run_attempt", "2"); ("steps", JSONObject) ])
    let invalid: Array[JSONValue] val =
      [ false; step.remove("name"); step.remove("number"); step.remove("status")
        step.remove("conclusion"); step.update("name", None)
        step.update("number", None); step.update("status", None)
        step.update("name", false); step.update("number", "3")
        step.update("status", false); step.update("conclusion", false)
        step.update("started_at", false); step.update("completed_at", false) ]
    for bad in invalid.values() do
      let broken = JSONArray.push(first).push(bad)
      _TestRejectsMalformed(h, converter, obj, [ ("steps", broken) ])
    end

class \nodoc\ _TestWorkflowJobPage is UnitTest
  fun name(): String => "workflow-jobs/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("jobs", JSONArray)
    let convert = _NamedArrayPage[WorkflowJob]("jobs", WorkflowJobJSONConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    let jobs = JSONArray.push(_WorkflowJobTests.data("first"))
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("jobs", None)
        obj.update("jobs", JSONObject)
        obj.update("jobs", jobs.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed workflow job page to fail conversion")
      end
    end

class \nodoc\ iso _TestWorkflowJob is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "workflow-jobs/" + _status.string() +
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
        let path = "/repos/o/r/actions/jobs/"
        if not request.at("GET " + path + "160449565654 HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _WorkflowJobTests.data("running")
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
          GetWorkflowJob._apply_at(url, "o", "r", 160449565654, creds)
            .next[None]({(result: WorkflowJobOrError) =>
              match result
              | let v: WorkflowJob
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("running", v.name)
                h.assert_eq[I64](160449565654, v.id)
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

class \nodoc\ _TestWorkflowJobsPrevious is UnitTest
  fun name(): String => "workflow-jobs/previous"

  fun ref apply(h: TestHelper) ? =>
    let jobs = JSONArray
      .push(_WorkflowJobTests.data("first"))
      .push(_WorkflowJobTests.data("second").update("id", I64(2)))
    let page =
      _NamedArrayPage[WorkflowJob]("jobs", WorkflowJobJSONConverter)(
        JSONNav(JSONObject.update("jobs", jobs)),
        "</previous>; rel=\"prev\"",
        _TestDummyCredentials(h))?
    h.assert_eq[USize](2, page.results.size())
    h.assert_eq[String]("first", page.results(0)?.name)
    h.assert_eq[String]("second", page.results(1)?.name)
    h.assert_true(page.next_page() is None)
    h.long_test(2_000_000_000)
    match page.prev_page()
    | let p: Promise[(PaginatedList[WorkflowJob] | req.RequestError)] =>
      p.next[None]({(result: (PaginatedList[WorkflowJob] | req.RequestError)) =>
        match result
        | let _: req.InvalidURL => h.complete(true)
        else h.complete(false)
        end
      })
    else h.complete(false)
    end

class \nodoc\ iso _TestAttemptJobs is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "workflow-attempt-jobs/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let run = _WorkflowArtifactTests.run(url + "/mock", creds)?
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        let path = "/mock/attempts/3/jobs"
        if not request.at("GET " + path + " HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let body =
          if malformed then """{"jobs":[{}]}"""
          else """{"jobs":[]}"""
          end
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, malformed) =>
          run.get_attempt_jobs(3)
            .next[None](
              {(result: (PaginatedList[WorkflowJob] | req.RequestError)) =>
                match result
                | let page: PaginatedList[WorkflowJob]
                  if (status == 200) and not malformed
                =>
                  h.assert_eq[USize](0, page.results.size())
                  h.assert_true(page.next_page() is None)
                | req.ConversionFailed if malformed => None
                | let e: req.UnexpectedStatus if status == 404 =>
                  _TestAssertRequestError(
                    h, req.UnexpectedStatus(404, "oops"), e)
                | let e: req.RequestError => h.fail(e.message())
                else h.fail("expected a request error")
                end
                h.complete(true)
              })
        } val)
    h.dispose_when_done(listener)
