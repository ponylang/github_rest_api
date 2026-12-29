use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryPermissionTests
  fun data(): JSONObject =>
    let flags = JSONObject
      .update("pull", true)
      .update("push", false)
      .update("admin", false)
    let account = _CollaboratorTests.entry("one").update("permissions", flags)
    JSONObject.update("permission", "read")
      .update("role_name", "triage")
      .update("user", account)

  fun tests(test: PonyTest) =>
    test(_TestRepositoryPermissionFields)
    test(_TestRepositoryPermissionResponse("52102", false, 200))
    test(_TestRepositoryPermissionResponse("52103", true, 200))
    test(_TestRepositoryPermissionResponse("52104", false, 404))
    test(_TestRepositoryPermissionResponse("52105", true, 404))
    test(_TestRepositoryPermissionResponse("52106", false, 200, true))
    test(_TestRepositoryPermissionResponse("52107", true, 200, true))
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[RepositoryPermission](
        "repository-permission/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[RepositoryPermissionOrError]
        =>
          GetRepositoryPermission._apply_at(
            "https://x", owner, repo, "u", creds)
        } val))
    end
    for (name, login) in
      [("empty", ""); ("dot", "."); ("dotdot", "..")].values()
    do
      for oo in [true; false].values() do
        let prefix = if oo then "oo/" else "get/" end
        test(_TestInvalidPathSegmentError[RepositoryPermission](
          "repository-permission/" + prefix + name,
          "Username cannot be empty, \".\", or \"..\"",
          {(creds: req.Credentials)(login, oo)
            : Promise[RepositoryPermissionOrError]
          =>
            if oo then
              _RepositoryPermissionTests.via_repo("https://x", login, creds)
            else
              GetRepositoryPermission._apply_at(
                "https://x", "o", "r", login, creds)
            end
          } val))
      end
    end
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[RepositoryPermission](
        "repository-permission/" + name,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[RepositoryPermissionOrError]
        =>
          _RepositoryPermissionTests.via_repo("https://x" + suffix, "u", creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[RepositoryPermission](
      "repository-permission/template",
      {(creds: req.Credentials): Promise[RepositoryPermissionOrError] =>
        GetRepositoryPermission._apply_at("https://bad{", "o", "r", "u", creds)
      } val))

  fun via_repo(base: String, username: String, creds: req.Credentials)
    : Promise[RepositoryPermissionOrError]
  =>
    try
      _WorkflowDispatchTests.repo(base, creds)?.get_permission(username)
    else
      Promise[RepositoryPermissionOrError] .> apply(req.ConversionFailed)
    end

class \nodoc\ _TestRepositoryPermissionFields is UnitTest
  fun name(): String => "repository-permission/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _RepositoryPermissionTests.data()
    let convert = RepositoryPermissionJSONConverter
    let item = convert(JSONNav(data), creds)?
    h.assert_eq[String]("read", item.permission)
    h.assert_eq[String]("triage", item.role_name)
    h.assert_eq[String]("custom-one", item.collaborator.role_name)
    h.assert_eq[String]("login_one", item.collaborator.user.login)
    let flags = item.collaborator.permissions as CollaboratorPermissions
    h.assert_true(flags.pull)
    let other = data.update("permission", "none").update("role_name", "custom")
    let result = convert(JSONNav(other), creds)?
    h.assert_eq[String]("none", result.permission)
    h.assert_eq[String]("custom", result.role_name)
    let keys: Array[String] val = ["permission"; "role_name"; "user"]
    _TestRequiredFields[RepositoryPermission](h, convert, data, keys)
    for key in keys.values() do
      _reject(h, data.update(key, None))
      _reject(h, data.update(key, true))
    end
    let account = _CollaboratorTests.entry("one")
    let minimal = convert(JSONNav(data.update("user", account)), creds)?
    h.assert_true(minimal.collaborator.permissions is None)
    _reject(h, data.update("user", account.remove("role_name")))
    _reject(h, data.update("user", account.remove("id")))

  fun _reject(h: TestHelper, bad: JSONObject) =>
    try
      RepositoryPermissionJSONConverter(JSONNav(bad), _TestDummyCredentials(h))?
      h.fail("Expected repository permission conversion to fail")
    end

class \nodoc\ iso _TestRepositoryPermissionResponse is UnitTest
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
    "repository-permission/" + (if _oo then "oo/" else "get/" end) +
      _status.string() + if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let oo = _oo
    let status = _status
    let malformed = _malformed
    let data = _RepositoryPermissionTests.data()
    let body: String val =
      if status != 200 then
        "oops"
      elseif malformed then
        data.update("user", None).print()
      else
        data.print()
      end
    let responder: _Responder =
      {(request: String): String =>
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
        {()(h, oo, status, malformed) =>
          let result =
            if oo then repo.get_permission("login_one")
            else
              GetRepositoryPermission._apply_at(
                url, "o", "r", "login_one", creds)
            end
          result.next[None]({(value: RepositoryPermissionOrError) =>
            match value
            | let item: RepositoryPermission
              if (status == 200) and not malformed
            =>
              h.assert_eq[String]("read", item.permission)
              h.assert_eq[String]("triage", item.role_name)
              h.assert_eq[String]("login_one", item.collaborator.user.login)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if status != 200 =>
              let expected = req.UnexpectedStatus(status, "oops")
              _TestAssertRequestError(h, expected, e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
