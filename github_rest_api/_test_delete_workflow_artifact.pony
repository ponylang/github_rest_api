use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _DeleteWorkflowArtifactTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[req.Deleted](
      "artifact-delete/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteWorkflowArtifact._apply_at(
          "https://example.invalid", "", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "artifact-delete/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteWorkflowArtifact._apply_at(
          "https://example.invalid", "o", "..", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "artifact-delete/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .delete_workflow_artifact(7)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "artifact-delete/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .delete_workflow_artifact(7)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "artifact-delete/template",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteWorkflowArtifact._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    _response(test, "50515", false, 204)
    _response(test, "50516", true, 204)
    _response(test, "50517", false, 404)
    _response(test, "50518", true, 404)
    _response(test, "50519", true, 200)

  fun _response(test: PonyTest, port: String, oo: Bool, status: U16) =>
    let prefix = if oo then "oo/" else "primitive/" end
    let base_path = if oo then "/mock" else "/repos/o/r" end
    test(_TestActionsDeletion(
      "artifact-delete/" + prefix + status.string(),
      port,
      base_path + "/actions/artifacts/7",
      status,
      {(base: String, creds: req.Credentials)(oo)
        : Promise[req.DeletedOrError]
      =>
        if oo then
          try
            _WorkflowDispatchTests.repo(base, creds)?
              .delete_workflow_artifact(7)
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        else
          DeleteWorkflowArtifact._apply_at(base, "o", "r", 7, creds)
        end
      } val))

class \nodoc\ iso _TestActionsDeletion is UnitTest
  let _name: String
  let _port: String
  let _path: String
  let _status: U16
  let _call: {(String, req.Credentials): Promise[req.DeletedOrError]} val

  new iso create(
    name': String,
    port: String,
    path: String,
    status: U16,
    call: {(String, req.Credentials): Promise[req.DeletedOrError]} val)
  =>
    _name = name'
    _port = port
    _path = path
    _status = status
    _call = call

  fun name(): String => _name

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_write")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let path = _path
    let call = _call
    let status = _status
    let responder: _Responder =
      {(request: String): String =>
        let empty =
          try (request.find("\r\n\r\n")? + 4).usize() == request.size()
          else false
          end
        if
          (not request.at("DELETE " + path + " HTTP/1.1\r\n")) or
          (not request.contains("\r\nauthorization: Bearer ghp_write\r\n")) or
          (not empty)
        then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 204 then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 " + status.string() +
            " Response\r\nContent-Length: 4\r\n\r\noops"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status) =>
          call(url, creds).next[None]({(result: req.DeletedOrError) =>
            match result
            | req.Deleted if status == 204 => None
            | let e: req.UnexpectedStatus if status != 204 =>
              _TestAssertRequestError(
                h, req.UnexpectedStatus(status, "oops"), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected an error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
