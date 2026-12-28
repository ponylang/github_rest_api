use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _WorkflowStateTests
  fun tests(test: PonyTest) =>
    for (label, action, port) in
      [ ("enable", EnableWorkflow, U16(51204))
        ("disable", DisableWorkflow, U16(51210)) ].values()
    do
      let prefix: String = "workflow-state/" + label
      test(_TestInvalidWriteTemplate[req.Deleted](
        prefix + "/template",
        {(creds: req.Credentials)(action): Promise[req.DeletedOrError] =>
          action._apply_at("https://bad{", "o", "r", "pr.yml", creds)
        } val))
      for (field, owner, repo, workflow) in
        [ ("Owner", "", "r", "pr.yml")
          ("Repository", "o", ".", "pr.yml")
          ("Workflow", "o", "r", "..") ].values()
      do
        test(_TestInvalidPathSegmentError[req.Deleted](
          prefix + "/" + field,
          field + " cannot be empty, \".\", or \"..\"",
          {(creds: req.Credentials)(action, owner, repo, workflow)
            : Promise[req.DeletedOrError]
          =>
            action._apply_at("https://x", owner, repo, workflow, creds)
          } val))
      end
      for (kind, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
        test(_TestInvalidPathSegmentError[req.Deleted](
          prefix + "/" + kind,
          "Expected a workflow URL without a query or fragment",
          {(creds: req.Credentials)(action, suffix): Promise[req.DeletedOrError]
          =>
            try
              let wf = _WorkflowTests.workflow("https://x/w" + suffix, creds)?
              if action is EnableWorkflow then wf.enable() else wf.disable() end
            else
              Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
            end
          } val))
      end
      for (offset, status) in
        [ (U16(0), U16(204)); (U16(1), U16(200)); (U16(2), U16(404)) ].values()
      do
        test(_TestWorkflowState(
          prefix, (port + offset).string(), action, false, status))
        test(_TestWorkflowState(
          prefix, (port + offset + 3).string(), action, true, status))
      end
    end

class \nodoc\ iso _TestWorkflowState is UnitTest
  let _prefix: String
  let _port: String
  let _action: (EnableWorkflow | DisableWorkflow)
  let _oo: Bool
  let _status: U16

  new iso create(
    prefix: String,
    port: String,
    action: (EnableWorkflow | DisableWorkflow),
    oo: Bool,
    status: U16)
  =>
    _prefix = prefix
    _port = port
    _action = action
    _oo = oo
    _status = status

  fun name(): String =>
    _prefix + (if _oo then "/oo/" else "/functional/" end) + _status.string()

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_user")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let action = _action
    let oo = _oo
    let status = _status
    let enable = action is EnableWorkflow
    let suffix = if enable then "/enable" else "/disable" end
    let state = if enable then "active" else "disabled_manually" end
    let obj = _WorkflowTests.data("PR")
      .update("url", url + "/custom")
      .update("state", state)
    let wf = WorkflowJSONConverter(JSONNav(obj), creds)?
    let path =
      if oo then "/custom" else "/repos/o/r/actions/workflows/51896431005" end
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(request.at("PUT " + path + suffix + " HTTP/1.1\r\n"))
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_user\r\n"))
        h.assert_eq[String]("", _TestRequestBody(request))
        if status == 204 then return "HTTP/1.1 204 No Content\r\n\r\n" end
        "HTTP/1.1 " + status.string() + " Test\r\nContent-Length: 4\r\n\r\noops"
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status) =>
          let result =
            if not oo then action._apply_at(url, "o", "r", "51896431005", creds)
            elseif enable then wf.enable()
            else wf.disable()
            end
          result.next[None]({(value: req.DeletedOrError) =>
            match \exhaustive\ value
            | req.Deleted => h.assert_eq[U16](204, status)
            | let e: req.UnexpectedStatus if status != 204 =>
              _TestAssertRequestError(
                h, req.UnexpectedStatus(status, "oops"), e)
            | let e: req.RequestError => h.fail(e.message())
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
