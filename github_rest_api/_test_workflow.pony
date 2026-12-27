use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _WorkflowTests
  fun tests(test: PonyTest) =>
    test(_TestWorkflowFields)
    test(_TestWorkflowPage)
    test(_TestWorkflow("49100", 200))
    test(_TestWorkflow("49101", 404))
    test(_TestWorkflow("49102", 200 where malformed = true))
    test(_TestFollowsNextPage[Workflow](
      "workflows/follows-next-page",
      "49103",
      page(data("first")),
      page(data("second")),
      "first",
      "second",
      {(workflow: Workflow): String => workflow.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Workflow] | req.RequestError)]
      =>
        GetRepositoryWorkflows._apply_at(base_url, "o", "r", creds)
      } val where authenticated = true))
    test(_TestFollowsNextPage[WorkflowRun](
      "workflows/runs-next-page",
      "49104",
      _WorkflowRunTests.page(_WorkflowRunTests.data("one")),
      _WorkflowRunTests.page(_WorkflowRunTests.data("two")),
      "one",
      "two",
      {(run: WorkflowRun): String => run.display_title } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at(base_url, "o", "r", "pr.yml", creds)
      } val where authenticated = true))
    test(_TestInvalidPathSegmentError[PaginatedList[Workflow]](
      "workflows/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Workflow] | req.RequestError)]
      =>
        GetRepositoryWorkflows._apply_at("https://x", ".", "r", creds)
      } val))
    test(_TestInvalidPathSegmentError[Workflow](
      "workflows/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowOrError] =>
        GetWorkflow._apply_at("https://x", "o", "..", "pr.yml", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowRun]](
      "workflows/runs-owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at("https://x", "", "r", "pr.yml", creds)
      } val))
    test(_TestInvalidPathSegmentError[Workflow](
      "workflows/empty",
      "Workflow cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowOrError] =>
        GetWorkflow._apply_at("https://x", "o", "r", "", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowRun]](
      "workflows/dot",
      "Workflow cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at("https://x", "o", "r", ".", creds)
      } val))
    test(_TestInvalidPathSegmentError[Workflow](
      "workflows/dot-dot",
      "Workflow cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowOrError] =>
        GetWorkflow._apply_at("https://x", "o", "r", "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[Workflow](
      "workflows/template",
      {(creds: req.Credentials): Promise[WorkflowOrError] =>
        GetWorkflow._apply_at("https://bad{", "o", "r", "pr.yml", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[WorkflowRun]](
      "workflows/runs-template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at("https://bad{", "o", "r", "7", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[Workflow]](
      "workflows/list-query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Workflow] | req.RequestError)]
      =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/?", creds)?
            .get_workflows()
        else
          Promise[(PaginatedList[Workflow] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[Workflow](
      "workflows/get-fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[WorkflowOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/#", creds)?
            .get_workflow("pr.yml")
        else
          Promise[WorkflowOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowRun]](
      "workflows/runs-query",
      "Expected a workflow URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          _WorkflowTests.workflow("https://example.invalid/?", creds)?.get_runs()
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowRun]](
      "workflows/runs-fragment",
      "Expected a workflow URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          _WorkflowTests.workflow("https://example.invalid/#", creds)?.get_runs()
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))

  fun workflow(url: String, creds: req.Credentials): Workflow ? =>
    WorkflowJSONConverter(JSONNav(data("PR").update("url", url)), creds)?

  fun page(obj: JSONObject): String =>
    JSONObject.update("workflows", JSONArray.push(obj)).print()

  fun data(name: String): JSONObject =>
    JSONObject
      .update("id", I64(51896431005))
      .update("name", name)
      .update("state", "future_state")
      .update("path", ".github/workflows/pr.yml")
      .update("url", "api")
      .update("html_url", "web")
      .update("badge_url", "badge")
      .update("created_at", "created")
      .update("updated_at", "updated")

class \nodoc\ _TestWorkflowFields is UnitTest
  fun name(): String => "workflows/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _WorkflowTests.data("PR")
    let creds = _TestDummyCredentials(h)
    let convert = WorkflowJSONConverter
    let wf = convert(JSONNav(obj), creds)?
    h.assert_eq[I64](51896431005, wf.id)
    h.assert_eq[String]("PR", wf.name)
    h.assert_eq[String]("future_state", wf.state)
    h.assert_eq[String](".github/workflows/pr.yml", wf.path)
    h.assert_eq[String]("api", wf.url)
    h.assert_eq[String]("web", wf.html_url)
    h.assert_eq[String]("badge", wf.badge_url)
    h.assert_eq[String]("created", wf.created_at)
    h.assert_eq[String]("updated", wf.updated_at)
    h.assert_true(wf.deleted_at is None)
    let gone = convert(JSONNav(obj.update("deleted_at", "deleted")), creds)?
    h.assert_eq[String]("deleted", gone.deleted_at as String)
    _TestRequiredFields(
      h,
      convert,
      obj,
      [ "id"; "name"; "state"; "path"; "url"; "html_url"; "badge_url"
        "created_at"; "updated_at" ])
    _TestRejectsMalformed(
      h,
      convert,
      obj,
      [ ("id", None); ("name", None); ("state", None); ("path", None)
        ("url", None); ("html_url", None); ("badge_url", None)
        ("created_at", None); ("updated_at", None); ("deleted_at", None)
        ("id", "1"); ("name", false); ("state", false); ("path", false)
        ("url", false); ("html_url", false); ("badge_url", false)
        ("created_at", false); ("updated_at", false); ("deleted_at", false) ])

class \nodoc\ _TestWorkflowPage is UnitTest
  fun name(): String => "workflows/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("workflows", JSONArray)
    let convert = _NamedArrayPage[Workflow]("workflows", WorkflowJSONConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    let workflows = JSONArray.push(_WorkflowTests.data("first"))
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("workflows", None)
        obj.update("workflows", JSONObject)
        obj.update("workflows", workflows.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed workflow page to fail conversion")
      end
    end

class \nodoc\ iso _TestWorkflow is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "workflows/" + _status.string() +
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
        let path = "/repos/o/r/actions/workflows/"
        if not request.at("GET " + path + "51896431005 HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _WorkflowTests.data("running")
        let body =
          if malformed then obj.update("state", false).print()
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
          GetWorkflow._apply_at(url, "o", "r", "51896431005", creds)
            .next[None]({(result: WorkflowOrError) =>
              match result
              | let v: Workflow
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("running", v.name)
                h.assert_eq[I64](51896431005, v.id)
                h.assert_true(v.deleted_at is None)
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
