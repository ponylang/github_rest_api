use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _WorkflowDispatchTests
  fun tests(test: PonyTest) =>
    test(_TestWorkflowDispatchFields)
    test(_TestInvalidPathSegmentError[WorkflowDispatch](
      "workflow-dispatch/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowDispatchOrError] =>
        DispatchWorkflow._apply_at(
          "https://example.invalid", "", "r", "a.yml", "main", creds)
      } val))
    test(_TestInvalidPathSegmentError[WorkflowDispatch](
      "workflow-dispatch/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowDispatchOrError] =>
        DispatchWorkflow._apply_at(
          "https://example.invalid", "o", ".", "a.yml", "main", creds)
      } val))
    test(_TestInvalidPathSegmentError[WorkflowDispatch](
      "workflow-dispatch/workflow",
      "Workflow cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowDispatchOrError] =>
        DispatchWorkflow._apply_at(
          "https://example.invalid", "o", "r", "..", "main", creds)
      } val))
    test(_TestInvalidWriteTemplate[WorkflowDispatch](
      "workflow-dispatch/template",
      {(creds: req.Credentials): Promise[WorkflowDispatchOrError] =>
        DispatchWorkflow._apply_at("https://bad{", "o", "r", "a", "main", creds)
      } val))
    _invalid_url(test, "query", "?x=1")
    _invalid_url(test, "fragment", "#details")
    test(_TestDispatch("48786", 200))
    test(_TestDispatch("48787", 200 where malformed = true))
    test(_TestDispatch("48788", 204))
    test(_TestDispatch("48789", 422))

  fun _invalid_url(test: PonyTest, key: String, suffix: String) =>
    test(_TestInvalidPathSegmentError[WorkflowDispatch](
      "workflow-dispatch/" + key,
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials)(suffix): Promise[WorkflowDispatchOrError] =>
        try
          let data = _TestRepositoryJSON("x")
            .update("url", "https://example.invalid/repos/o/r" + suffix)
          RepositoryJSONConverter(JSONNav(data), creds)?
            .dispatch_workflow("build.yml", "main")
        else
          Promise[WorkflowDispatchOrError] .> apply(req.ConversionFailed)
        end
      } val))

  fun repo(url: String, creds: req.Credentials): Repository ? =>
    let data = _TestRepositoryJSON("x").update("url", url + "/mock")
    RepositoryJSONConverter(JSONNav(data), creds)?

  fun response(): JSONObject =>
    JSONObject
      .update("workflow_run_id", I64(43436852966))
      .update("run_url", "api")
      .update("html_url", "web")

class \nodoc\ _TestWorkflowDispatchFields is UnitTest
  fun name(): String => "workflow-dispatch/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _WorkflowDispatchTests.response()
    let converter = WorkflowDispatchJSONConverter
    let result = converter(JSONNav(obj), _TestDummyCredentials(h))?
    h.assert_eq[I64](43436852966, result.workflow_run_id)
    h.assert_eq[String]("api", result.run_url)
    h.assert_eq[String]("web", result.html_url)
    _TestRequiredFields(
      h, converter, obj, ["workflow_run_id"; "run_url"; "html_url"])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("workflow_run_id", "42")
        ("run_url", false)
        ("html_url", None) ])

class \nodoc\ iso _TestDispatch is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "workflow-dispatch/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        if status == 204 then
          return "HTTP/1.1 204 No Content\r\n\r\n"
        elseif status == 422 then
          return "HTTP/1.1 422 Invalid\r\nContent-Length: 4\r\n\r\noops"
        end
        let body =
          if malformed then "{}"
          else _WorkflowDispatchTests.response().print()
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
          repo.dispatch_workflow("build.yml", "main")
            .next[None]({(result: WorkflowDispatchOrError) =>
              match result
              | let run: WorkflowDispatch
                if (status == 200) and not malformed
              =>
                h.assert_eq[I64](43436852966, run.workflow_run_id)
                h.assert_eq[String]("web", run.html_url)
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status != 200 =>
                let body = if status == 422 then "oops" else "" end
                _TestAssertRequestError(
                  h, req.UnexpectedStatus(status, body), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
