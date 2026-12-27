use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _WorkflowArtifactTests
  fun tests(test: PonyTest) =>
    test(_TestWorkflowArtifactFields)
    test(_TestWorkflowArtifactPage)
    test(_TestInvalidPathSegmentError[WorkflowArtifact](
      "workflow-artifacts/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowArtifactOrError] =>
        GetWorkflowArtifact._apply_at(
          "https://example.invalid", ".", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowArtifact]](
      "workflow-artifacts/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetRepositoryWorkflowArtifacts._apply_at(
          "https://example.invalid", "o", "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[WorkflowArtifact](
      "workflow-artifacts/template",
      {(creds: req.Credentials): Promise[WorkflowArtifactOrError] =>
        GetWorkflowArtifact._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    let msg = "Expected a repository URL without a query or fragment"
    test(_TestInvalidPathSegmentError[WorkflowArtifact](
      "workflow-artifacts/fragment",
      msg,
      {(creds: req.Credentials): Promise[WorkflowArtifactOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/#", creds)?
            .get_workflow_artifact(7)
        else
          Promise[WorkflowArtifactOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowArtifact]](
      "workflow-artifacts/query",
      msg,
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/?", creds)?
            .get_workflow_artifacts()
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowArtifact]](
      "workflow-artifacts/run-owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetWorkflowRunArtifacts._apply_at(
          "https://example.invalid", "", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowArtifact]](
      "workflow-artifacts/run-query",
      "Expected a run URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          _WorkflowArtifactTests.run("https://example.invalid/?", creds)?
            .get_artifacts()
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[WorkflowArtifact]](
      "workflow-artifacts/run-fragment",
      "Expected a run URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          _WorkflowArtifactTests.run("https://example.invalid/#", creds)?
            .get_artifacts()
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestFollowsNextPage[WorkflowArtifact](
      "workflow-artifacts/repo-next",
      "48960",
      page("one"),
      page("two"),
      "one",
      "two",
      {(a: WorkflowArtifact): String => a.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetRepositoryWorkflowArtifacts._apply_at(base_url, "o", "r", creds)
      } val where authenticated = true))
    test(_TestFollowsNextPage[WorkflowArtifact](
      "workflow-artifacts/run-next",
      "48961",
      page("one"),
      page("two"),
      "one",
      "two",
      {(a: WorkflowArtifact): String => a.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetWorkflowRunArtifacts._apply_at(base_url, "o", "r", 7, creds)
      } val where authenticated = true))
    test(_TestWorkflowArtifact("48962", 200))
    test(_TestWorkflowArtifact("48963", 404))
    test(_TestWorkflowArtifact("48964", 200 where malformed = true))

  fun run(url: String, creds: req.Credentials): WorkflowRun ? =>
    let obj = _WorkflowRunTests.data("PR").update("url", url)
    WorkflowRunJSONConverter(JSONNav(obj), creds)?

  fun page(name: String): String =>
    JSONObject.update("artifacts", JSONArray.push(data(name))).print()

  fun data(name: String): JSONObject =>
    JSONObject
      .update("id", I64(17906341241))
      .update("name", name)
      .update("size_in_bytes", I64(486048196))
      .update("url", "api")
      .update("archive_download_url", "archive")
      .update("expired", false)
      .update("created_at", "created")
      .update("updated_at", "updated")
      .update("expires_at", "expires")

class \nodoc\ _TestWorkflowArtifactFields is UnitTest
  fun name(): String => "workflow-artifacts/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _WorkflowArtifactTests.data("build")
    let converter = WorkflowArtifactJSONConverter
    let creds = _TestDummyCredentials(h)
    let a = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](17906341241, a.id)
    h.assert_eq[String]("build", a.name)
    h.assert_eq[I64](486048196, a.size_in_bytes)
    h.assert_eq[String]("api", a.url)
    h.assert_eq[String]("archive", a.archive_download_url)
    h.assert_false(a.expired)
    h.assert_eq[String]("created", a.created_at)
    h.assert_eq[String]("updated", a.updated_at)
    h.assert_eq[String]("expires", a.expires_at)
    h.assert_true(a.digest is None)
    h.assert_true(a.workflow_run_id is None)
    let full = obj
      .update("expired", true)
      .update("digest", "sha256:example")
      .update("workflow_run", JSONObject.update("id", I64(51923972304)))
      .update("extra", true)
    let b = converter(JSONNav(full), creds)?
    h.assert_true(b.expired)
    h.assert_eq[String]("sha256:example", b.digest as String)
    h.assert_eq[I64](51923972304, b.workflow_run_id as I64)
    let blank = obj.update("digest", None).update("workflow_run", None)
    let c = converter(JSONNav(blank), creds)?
    h.assert_true(c.digest is None)
    h.assert_true(c.workflow_run_id is None)
    let no_id = obj.update("workflow_run", JSONObject)
    h.assert_true(converter(JSONNav(no_id), creds)?.workflow_run_id is None)
    for key in obj.keys() do
      try
        converter(JSONNav(obj.remove(key)), creds)?
        h.fail("expected a missing " + key + " to fail conversion")
      end
    end
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("id", "1"); ("name", false); ("size_in_bytes", "1")
        ("url", None); ("archive_download_url", None); ("expired", "true")
        ("created_at", None); ("updated_at", None); ("expires_at", None)
        ("created_at", false); ("updated_at", false); ("expires_at", false)
        ("digest", false); ("workflow_run", false)
        ("workflow_run", JSONObject.update("id", None))
        ("workflow_run", JSONObject.update("id", "1")) ])

class \nodoc\ _TestWorkflowArtifactPage is UnitTest
  fun name(): String => "workflow-artifacts/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("artifacts", JSONArray)
    let convert =
      _NamedArrayPage[WorkflowArtifact](
        "artifacts", WorkflowArtifactJSONConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    let items = JSONArray.push(_WorkflowArtifactTests.data("first"))
    let both = items.push(_WorkflowArtifactTests.data("second"))
    let pair = convert(JSONNav(obj.update("artifacts", both)), "", creds)?
    h.assert_eq[USize](2, pair.results.size())
    h.assert_eq[String]("first", pair.results(0)?.name)
    h.assert_eq[String]("second", pair.results(1)?.name)
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("artifacts", None)
        obj.update("artifacts", JSONObject)
        obj.update("artifacts", items.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed artifact page to fail conversion")
      end
    end

class \nodoc\ iso _TestWorkflowArtifact is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "workflow-artifacts/" + _status.string() +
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
        let path = "/repos/o/r/actions/artifacts/"
        if not request.at("GET " + path + "17906341241 HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _WorkflowArtifactTests.data("build")
        let body =
          if malformed then obj.update("expires_at", None).print()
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
          GetWorkflowArtifact._apply_at(url, "o", "r", 17906341241, creds)
            .next[None]({(result: WorkflowArtifactOrError) =>
              match result
              | let v: WorkflowArtifact
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("build", v.name)
                h.assert_eq[I64](17906341241, v.id)
                h.assert_true(v.digest is None)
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
