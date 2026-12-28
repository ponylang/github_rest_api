use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _WorkflowRunControlTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/rerun-job/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        RerunWorkflowJob._apply_at(
          "https://example.invalid", ".", "r", 5, creds)
      } val))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/rerun-job/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        RerunWorkflowJob._apply_at(
          "https://example.invalid", "o", "", 5, creds)
      } val))
    test(_TestInvalidWriteTemplate[WorkflowRunRequestAccepted](
      "workflow-control/rerun-job/template",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        RerunWorkflowJob._apply_at("https://bad{", "o", "r", 5, creds)
      } val))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/rerun-job/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/?", creds)?
            .rerun_workflow_job(5)
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/rerun-job/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/#", creds)?
            .rerun_workflow_job(5)
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestWorkflowControlResponse(
      "50706", RerunWorkflowJob, 201, ""))
    test(_TestWorkflowControlResponse(
      "50707", RerunWorkflowJob, 201, "{}", true))
    test(_TestWorkflowControlResponse(
      "50708", RerunWorkflowJob, 403, "denied"))
    test(_TestWorkflowControlResponse(
      "50709", RerunWorkflowJob, 202, "{}"))
    test(_TestWorkflowControlResponse(
      "50710", RerunWorkflowJob, 204, ""))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        RerunWorkflowRun._apply_at(
          "https://example.invalid", ".", "r", 5, creds)
      } val))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        RerunFailedWorkflowJobs._apply_at(
          "https://example.invalid", "o", "", 5, creds)
      } val))
    test(_TestInvalidWriteTemplate[WorkflowRunRequestAccepted](
      "workflow-control/template",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        CancelWorkflowRun._apply_at("https://bad{", "o", "r", 5, creds)
      } val))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/rerun/url",
      "Expected a workflow run URL without a query or fragment",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        try
          _WorkflowArtifactTests.run("https://example.invalid?x", creds)?
            .rerun()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestWorkflowControlResponse(
      "49614", RerunWorkflowRun, 201, ""))
    test(_TestWorkflowControlResponse(
      "49615", RerunWorkflowRun, 201, "{}", true))
    test(_TestWorkflowControlResponse(
      "49616", RerunWorkflowRun, 409, "busy"))
    test(_TestWorkflowControlResponse(
      "49617", RerunWorkflowRun, 204, ""))
    test(_TestWorkflowControlResponse(
      "49618", RerunWorkflowRun, 202, "{}"))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/rerun-failed-jobs/url",
      "Expected a workflow run URL without a query or fragment",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        try
          _WorkflowArtifactTests.run("https://example.invalid?x", creds)?
            .rerun_failed_jobs()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestWorkflowControlResponse(
      "49619", RerunFailedWorkflowJobs, 201, ""))
    test(_TestWorkflowControlResponse(
      "49620", RerunFailedWorkflowJobs, 201, "{}", true))
    test(_TestWorkflowControlResponse(
      "49621", RerunFailedWorkflowJobs, 409, "busy"))
    test(_TestWorkflowControlResponse(
      "49622", RerunFailedWorkflowJobs, 204, ""))
    test(_TestWorkflowControlResponse(
      "49623", RerunFailedWorkflowJobs, 202, "{}"))
    test(_TestInvalidPathSegmentError[WorkflowRunRequestAccepted](
      "workflow-control/cancel/url",
      "Expected a workflow run URL without a query or fragment",
      {(creds: req.Credentials): Promise[WorkflowRunRequestOrError] =>
        try
          _WorkflowArtifactTests.run("https://example.invalid#x", creds)?
            .cancel()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestWorkflowControlResponse(
      "49624", CancelWorkflowRun, 202, ""))
    test(_TestWorkflowControlResponse(
      "49625", CancelWorkflowRun, 202, "{}", true))
    test(_TestWorkflowControlResponse(
      "49626", CancelWorkflowRun, 409, "busy"))
    test(_TestWorkflowControlResponse(
      "49627", CancelWorkflowRun, 204, ""))
    test(_TestWorkflowControlResponse(
      "49628", CancelWorkflowRun, 201, "{}"))

type _RunControl is
  ( RerunWorkflowRun
  | RerunFailedWorkflowJobs
  | RerunWorkflowJob
  | CancelWorkflowRun )

class \nodoc\ iso _TestWorkflowControlResponse is UnitTest
  let _port: String
  let _action: _RunControl
  let _status: U16
  let _body: String
  let _redirect: Bool

  new iso create(
    port: String,
    action: _RunControl,
    status: U16,
    body: String,
    redirect: Bool = false)
  =>
    _port = port
    _action = action
    _status = status
    _body = body
    _redirect = redirect

  fun _suffix(): String =>
    match \exhaustive\ _action
    | RerunWorkflowJob => "rerun-job"
    | RerunWorkflowRun => "rerun"
    | RerunFailedWorkflowJobs => "rerun-failed-jobs"
    | CancelWorkflowRun => "cancel"
    end

  fun name(): String =>
    "workflow-control/" + _suffix() + "/" + _status.string() +
      if _redirect then "/redirect" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_user")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let action = _action
    let status = _status
    let body = _body
    let redirect = _redirect
    let path: String val =
      if action is RerunWorkflowJob then
        "/repos/o/r/actions/jobs/5/rerun"
      else
        "/repos/o/r/actions/runs/5/" + _suffix()
      end
    let expected: U16 = if action is CancelWorkflowRun then 202 else 201 end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        if action is CancelWorkflowRun then
          h.assert_true(request.at("\r\n\r\n", -4))
          h.assert_false(request.contains("\r\ncontent-type:"))
        else
          h.assert_true(request.contains("\r\ncontent-type: application/json"))
          let sent = """{"enable_debug_logging":true}"""
          h.assert_true(_TestWriteBodyMatches(request, sent))
        end
        if redirect then
          if request.at("POST " + path + " HTTP/1.1\r\n") then
            return _TestRedirectResponse("307 Temporary Redirect", "/mid")
          elseif request.at("POST /mid HTTP/1.1\r\n") then
            return _TestRedirectResponse("308 Permanent Redirect", "/done")
          end
          h.assert_true(request.at("POST /done HTTP/1.1\r\n"))
        else
          h.assert_true(request.at("POST " + path + " HTTP/1.1\r\n"))
        end
        if status == 204 then return "HTTP/1.1 204 No Content\r\n\r\n" end
        "HTTP/1.1 " + status.string() + " Test\r\nContent-Length: " +
          body.size().string() + "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, action, status, body, expected) =>
          let result =
            match \exhaustive\ action
            | RerunWorkflowJob =>
              RerunWorkflowJob._apply_at(url, "o", "r", 5, creds, true)
            | RerunWorkflowRun =>
              RerunWorkflowRun._apply_at(url, "o", "r", 5, creds, true)
            | RerunFailedWorkflowJobs =>
              RerunFailedWorkflowJobs._apply_at(url, "o", "r", 5, creds, true)
            | CancelWorkflowRun =>
              CancelWorkflowRun._apply_at(url, "o", "r", 5, creds)
            end
          result.next[None]({(value: WorkflowRunRequestOrError) =>
            match \exhaustive\ value
            | WorkflowRunRequestAccepted => h.assert_eq[U16](expected, status)
            | let e: req.UnexpectedStatus if status != expected =>
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | let e: req.RequestError => h.fail(e.message())
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
