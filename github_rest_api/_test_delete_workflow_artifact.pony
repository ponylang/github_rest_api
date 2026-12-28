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
    test(_TestWorkflowArtifactDeletion("50515", false, 204))
    test(_TestWorkflowArtifactDeletion("50516", true, 204))
    test(_TestWorkflowArtifactDeletion("50517", false, 404))
    test(_TestWorkflowArtifactDeletion("50518", true, 404))
    test(_TestWorkflowArtifactDeletion("50519", true, 200))

class \nodoc\ iso _TestWorkflowArtifactDeletion is UnitTest
  let _port: String
  let _oo: Bool
  let _status: U16

  new iso create(port: String, oo: Bool, status: U16) =>
    _port = port
    _oo = oo
    _status = status

  fun name(): String =>
    "artifact-delete/" +
      if _oo then "oo/" else "primitive/" end + _status.string()

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_write")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let oo = _oo
    let status = _status
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let path: String =
      (if oo then "/mock" else "/repos/o/r" end) + "/actions/artifacts/7"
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
        {()(h, oo, status) =>
          let p =
            if oo then repo.delete_workflow_artifact(7)
            else DeleteWorkflowArtifact._apply_at(url, "o", "r", 7, creds)
            end
          p.next[None]({(result: req.DeletedOrError) =>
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
