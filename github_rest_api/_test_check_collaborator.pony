use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CheckCollaboratorTests
  fun tests(test: PonyTest) =>
    test(_TestCheckCollaboratorResponse("52202", false, 204))
    test(_TestCheckCollaboratorResponse("52203", true, 204))
    test(_TestCheckCollaboratorResponse("52204", false, 404))
    test(_TestCheckCollaboratorResponse("52205", true, 404))
    test(_TestCheckCollaboratorResponse("52206", false, 200))
    test(_TestCheckCollaboratorResponse("52207", true, 500))
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[Bool](
        "check-collaborator/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo): Promise[req.BoolOrError] =>
          CheckRepositoryCollaborator._apply_at(
            "https://x", owner, repo, "u", creds)
        } val))
    end
    for (name, login) in
      [("empty", ""); ("dot", "."); ("dotdot", "..")].values()
    do
      for oo in [true; false].values() do
        let prefix = if oo then "oo/" else "get/" end
        test(_TestInvalidPathSegmentError[Bool](
          "check-collaborator/" + prefix + name,
          "Username cannot be empty, \".\", or \"..\"",
          {(creds: req.Credentials)(login, oo): Promise[req.BoolOrError] =>
            if oo then
              _CheckCollaboratorTests.via_repo("https://x", login, creds)
            else
              CheckRepositoryCollaborator._apply_at(
                "https://x", "o", "r", login, creds)
            end
          } val))
      end
    end
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[Bool](
        "check-collaborator/" + name,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[req.BoolOrError] =>
          _CheckCollaboratorTests.via_repo("https://x" + suffix, "u", creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[Bool](
      "check-collaborator/template",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckRepositoryCollaborator._apply_at(
          "https://bad{", "o", "r", "u", creds)
      } val))

  fun via_repo(base: String, username: String, creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    try
      _WorkflowDispatchTests.repo(base, creds)?.is_collaborator(username)
    else
      Promise[req.BoolOrError] .> apply(req.ConversionFailed)
    end

class \nodoc\ iso _TestCheckCollaboratorResponse is UnitTest
  let _port: String
  let _oo: Bool
  let _status: U16

  new iso create(port: String, oo: Bool, status: U16) =>
    _port = port
    _oo = oo
    _status = status

  fun name(): String =>
    "check-collaborator/" + (if _oo then "oo/" else "get/" end) +
      _status.string()

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let oo = _oo
    let status = _status
    let responder: _Responder =
      {(request: String): String =>
        if status == 204 then
          return "HTTP/1.1 204 No Content\r\n\r\n"
        end
        "HTTP/1.1 " + status.string() + " Test\r\nContent-Length: 4\r\n\r\noops"
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, oo, status) =>
          let result =
            if oo then repo.is_collaborator("alice")
            else
              CheckRepositoryCollaborator._apply_at(
                url, "o", "r", "alice", creds)
            end
          result.next[None]({(value: req.BoolOrError) =>
            match \exhaustive\ value
            | let member: Bool =>
              if (status == 204) or (status == 404) then
                h.assert_eq[Bool](status == 204, member)
              else
                h.fail("Expected a request error")
              end
            | let e: req.RequestError =>
              if (status == 204) or (status == 404) then
                h.fail(e.message())
              else
                let expected = req.UnexpectedStatus(status, "oops")
                _TestAssertRequestError(h, expected, e)
              end
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
