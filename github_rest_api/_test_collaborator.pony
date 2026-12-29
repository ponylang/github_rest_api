use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CollaboratorTests
  fun entry(name: String): JSONObject =>
    _TestUserJSON(name).update("role_name", "custom-" + name)

  fun page(name: String): String =>
    JSONArray.push(entry(name)).print()

  fun tests(test: PonyTest) =>
    test(_TestCollaboratorJSON)
    test(_TestCollaboratorResponse("52014", 404))
    test(_TestCollaboratorResponse("52015", 200))
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[Collaborator]](
        "collaborators/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[Collaborator] | req.RequestError)]
        =>
          GetRepositoryCollaborators._apply_at("https://x", owner, repo, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[Collaborator]](
      "collaborators/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Collaborator] | req.RequestError)]
      =>
        GetRepositoryCollaborators._apply_at("https://bad{", "o", "r", creds)
      } val))
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[Collaborator]](
        "collaborators/" + name,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[Collaborator] | req.RequestError)]
        =>
          _CollaboratorTests.request("https://x" + suffix, creds, true, false)
        } val))
    end
    for (name, port, oo) in
      [("functional", "52016", false); ("oo", "52017", true)].values()
    do
      test(_TestFollowsNextPage[Collaborator](
        "collaborators/next/" + name,
        port,
        page("one"),
        page("two"),
        "login_one",
        "login_two",
        {(item: Collaborator): String => item.user.login } val,
        {(base: String, creds: req.Credentials)(oo)
          : Promise[(PaginatedList[Collaborator] | req.RequestError)]
        =>
          _CollaboratorTests.request(base, creds, oo, true)
        } val where authenticated = true))
    end

  fun request(base: String, creds: req.Credentials, oo: Bool, options: Bool)
    : Promise[(PaginatedList[Collaborator] | req.RequestError)]
  =>
    try
      if oo then
        let repo = _WorkflowDispatchTests.repo(base, creds)?
        if not options then return repo.get_collaborators() end
        repo.get_collaborators(
          MakePerPage(7) as PerPage, OutsideCollaborators, PushPermission)
      elseif options then
        GetRepositoryCollaborators._apply_at(
          base,
          "a/b",
          "r x",
          creds,
          MakePerPage(7) as PerPage,
          OutsideCollaborators,
          PushPermission)
      else
        GetRepositoryCollaborators._apply_at(base, "a/b", "r x", creds)
      end
    else
      Promise[(PaginatedList[Collaborator] | req.RequestError)]
        .> apply(req.ConversionFailed)
    end

class \nodoc\ iso _TestCollaboratorResponse is UnitTest
  let _port: String
  let _status: U16

  new iso create(port: String, status: U16) =>
    _port = port
    _status = status

  fun name(): String =>
    if _status == 200 then "collaborators/malformed"
    else "collaborators/404"
    end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let responder: _Responder =
      {(request: String): String =>
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let items = JSONArray.push(_CollaboratorTests.entry("one"))
        let body = items.push(_TestUserJSON("two")).print()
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
        {()(h, status) =>
          _CollaboratorTests.request(url, creds, false, false)
            .next[None]({(result: (PaginatedList[Collaborator] |
              req.RequestError))
            =>
              match result
              | req.ConversionFailed if status == 200 => None
              | let e: req.UnexpectedStatus if status == 404 =>
                _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCollaboratorJSON is UnitTest
  fun name(): String => "collaborators/json"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let entry = _CollaboratorTests.entry("one")
    let flags = JSONObject
      .update("pull", true)
      .update("push", false)
      .update("admin", false)
    _TestRequiredFields[Collaborator](
      h, CollaboratorJSONConverter, entry, ["login"; "role_name"])
    _TestRequiredFields[CollaboratorPermissions](
      h, CollaboratorPermissionsJSONConverter, flags, ["pull"; "push"; "admin"])
    let item = CollaboratorJSONConverter(JSONNav(entry), creds)?
    h.assert_eq[String]("login_one", item.user.login)
    h.assert_eq[String]("custom-one", item.role_name)
    h.assert_true(item.permissions is None)
    let minimal = CollaboratorPermissionsJSONConverter(JSONNav(flags), creds)?
    h.assert_true(minimal.pull)
    h.assert_false(minimal.push)
    h.assert_false(minimal.admin)
    h.assert_true(minimal.triage is None)
    h.assert_true(minimal.maintain is None)
    let triage =
      CollaboratorPermissionsJSONConverter(
        JSONNav(flags.update("triage", false)), creds)?
    h.assert_false(triage.triage as Bool)
    h.assert_true(triage.maintain is None)
    let maintain =
      CollaboratorPermissionsJSONConverter(
        JSONNav(flags.update("maintain", true)), creds)?
    h.assert_true(maintain.maintain as Bool)
    h.assert_true(maintain.triage is None)
    let keys = ["pull"; "push"; "admin"; "triage"; "maintain"]
    for key in keys.values() do
      let values = JSONObject
        .update("pull", key == "pull")
        .update("push", key == "push")
        .update("admin", key == "admin")
        .update("triage", key == "triage")
        .update("maintain", key == "maintain")
      let full = entry.update("permissions", values)
      let result = CollaboratorJSONConverter(JSONNav(full), creds)?
      let p = result.permissions as CollaboratorPermissions
      h.assert_eq[Bool](key == "pull", p.pull)
      h.assert_eq[Bool](key == "push", p.push)
      h.assert_eq[Bool](key == "admin", p.admin)
      h.assert_eq[Bool](key == "triage", p.triage as Bool)
      h.assert_eq[Bool](key == "maintain", p.maintain as Bool)
      _reject(h, entry.update("permissions", flags.update(key, "true")))
      _reject(h, entry.update("permissions", flags.update(key, None)))
    end
    _reject(h, entry.update("permissions", None))
    _reject(h, entry.update("permissions", JSONArray))
    _reject(h, entry.update("role_name", None))
    _reject(h, entry.update("role_name", true))
    let convert =
      PaginatedListJSONConverter[Collaborator](CollaboratorJSONConverter)
    let page = convert(JSONNav(JSONArray), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)

  fun _reject(h: TestHelper, bad: JSONObject) =>
    try
      CollaboratorJSONConverter(JSONNav(bad), _TestDummyCredentials(h))?
      h.fail("Expected collaborator conversion to fail")
    end
