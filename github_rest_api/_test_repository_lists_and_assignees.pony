use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepoListTestRepository
  fun apply(base_url: String, creds: req.Credentials): Repository ? =>
    let json = _TestRepositoryJSON("x")
      .update("forks_url", base_url + "/mock/forks")
      .update("assignees_url", base_url + "/mock/assignees{/user}")
    RepositoryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _RepositoryListAndAssigneeTests
  fun tests(test: PonyTest) =>
    test(_TestFollowsNextPage[Repository](
      "repo-lists/user-repos-follows-next-page",
      "48416",
      JSONArray.push(_TestRepositoryJSON("first")).print(),
      JSONArray.push(_TestRepositoryJSON("second")).print(),
      "rname_first",
      "rname_second",
      {(repo: Repository): String => repo.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetUserRepositories._apply_at(base_url, "octocat", creds)
      } val))
    test(_TestFollowsNextPage[User](
      "repo-lists/assignees-follows-next-page",
      "48417",
      JSONArray.push(_TestUserJSON("first")).print(),
      JSONArray.push(_TestUserJSON("second")).print(),
      "login_first",
      "login_second",
      {(user: User): String => user.login } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        GetRepositoryAssignees._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestCheckAssigneeTrueAndFalse)
    test(_TestNullRepositoryPushedAt)
    test(_TestAssigneeURLValidBoundaries)
    test(_TestInvalidWriteTemplate[PaginatedList[Repository]](
      "repo-lists/invalid-template/get-org-repos",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetOrganizationRepositories._apply_at("https://invalid{", "o", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Repository]](
      "repo-lists/invalid-template/get-user-repos",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetUserRepositories._apply_at("https://invalid{", "u", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Repository]](
      "repo-lists/invalid-template/get-repository-forks",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetRepositoryForks._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[User]](
      "repo-lists/invalid-template/get-repository-assignees",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        GetRepositoryAssignees._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[Bool](
      "repo-lists/invalid-template/check-repository-assignee",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckRepositoryAssignee._apply_at(
          "https://invalid{", "o", "r", "octocat", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[User]](
      "repo-lists/invalid-template/repo-get-assignees",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        try
          _RepoListTestRepository("https://invalid{", creds)?.get_assignees()
        else
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[Bool](
      "repo-lists/invalid-template/repo-can-assign",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          _RepoListTestRepository("https://invalid{", creds)?
            .can_assign("octocat")
        else
          Promise[req.BoolOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidAssigneeError(
      "repo-lists/invalid-template/repo-can-assign-plain-url",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          let json = _TestRepositoryJSON("x")
            .update("assignees_url", "https://example.invalid/mock/assignees")
          RepositoryJSONConverter(JSONNav(json), creds)?.can_assign("octocat")
        else
          Promise[req.BoolOrError] .> apply(req.ConversionFailed)
        end
      } val,
      "Repository assignees_url template does not accept a user"))
    test(_TestInvalidAssigneeError(
      "repo-lists/invalid-template/repo-can-assign-wrong-var",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          let json =
            _TestRepositoryJSON("x").update(
              "assignees_url",
              "https://example.invalid/mock/assignees{/other}")
          RepositoryJSONConverter(JSONNav(json), creds)?.can_assign("octocat")
        else
          Promise[req.BoolOrError] .> apply(req.ConversionFailed)
        end
      } val,
      "Repository assignees_url template does not accept a user"))
    test(_TestInvalidAssigneeError(
      "repo-lists/invalid-template/repo-can-assign-fragment-var",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          let json =
            _TestRepositoryJSON("x").update(
              "assignees_url",
              "https://example.invalid/mock/assignees{#user}")
          RepositoryJSONConverter(JSONNav(json), creds)?.can_assign("octocat")
        else
          Promise[req.BoolOrError] .> apply(req.ConversionFailed)
        end
      } val,
      "Repository assignees_url template does not accept a user"))
    for bad in [""; "."; ".."].values() do
      let tag' =
        if bad == "" then
          "empty"
        elseif bad == "." then
          "dot"
        else
          "dotdot"
        end
      test(_TestInvalidAssigneeError(
        "repo-lists/invalid-assignee/check/" + tag',
        {(creds: req.Credentials): Promise[req.BoolOrError] =>
          CheckRepositoryAssignee._apply_at(
            "https://example.invalid", "o", "r", bad, creds)
        } val))
      test(_TestInvalidAssigneeError(
        "repo-lists/invalid-owner/check/" + tag',
        {(creds: req.Credentials): Promise[req.BoolOrError] =>
          CheckRepositoryAssignee._apply_at(
            "https://example.invalid", bad, "r", "alice", creds)
        } val,
        "Owner cannot be empty, \".\", or \"..\""))
      test(_TestInvalidAssigneeError(
        "repo-lists/invalid-repo/check/" + tag',
        {(creds: req.Credentials): Promise[req.BoolOrError] =>
          CheckRepositoryAssignee._apply_at(
            "https://example.invalid", "o", bad, "alice", creds)
        } val,
        "Repository cannot be empty, \".\", or \"..\""))
      test(_TestInvalidAssigneeError(
        "repo-lists/invalid-assignee/repo-can-assign/" + tag',
        {(creds: req.Credentials): Promise[req.BoolOrError] =>
          try
            _RepoListTestRepository("https://example.invalid", creds)?
              .can_assign(bad)
          else
            Promise[req.BoolOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

class \nodoc\ _TestCheckAssigneeTrueAndFalse is UnitTest
  fun name(): String => "repo-lists/check-assignee-true-and-false"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48418"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_assign")?, sslctx)
    let repo = _RepoListTestRepository(base_url, creds)?
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_assign\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /repos/o/r/assignees/alice HTTP/1.1\r\n") or
          request.at("GET /mock/assignees/alice HTTP/1.1\r\n")
        then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("GET /repos/o/r/assignees/bob HTTP/1.1\r\n") or
          request.at("GET /mock/assignees/bob HTTP/1.1\r\n")
        then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /repos/old/r/assignees/alice HTTP/1.1\r\n") then
          "HTTP/1.1 301 Moved Permanently\r\nLocation: " + base_url +
            "/repos/o/r/assignees/alice\r\nContent-Length: 0\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds, repo) =>
          CheckRepositoryAssignee._apply_at(
            base_url, "o", "r", "alice", creds)
            .next[None](_CheckAssigneeChain~after_fn_true(
              h, base_url, creds, repo))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _CheckAssigneeChain
  fun after_fn_true(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    repo: Repository,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_true(ok, "expected alice assignable via primitive")
      CheckRepositoryAssignee._apply_at(base_url, "o", "r", "bob", creds)
        .next[None](this~_after_fn_false(h, base_url, creds, repo))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_fn_false(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    repo: Repository,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_false(ok, "expected bob not assignable via primitive")
      repo.can_assign("alice")
        .next[None](this~_after_oo_true(h, base_url, creds, repo))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_oo_true(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    repo: Repository,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_true(ok, "expected alice assignable via repo.can_assign")
      repo.can_assign("bob")
        .next[None](this~_after_oo_false(h, base_url, creds))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_oo_false(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_false(ok, "expected bob not assignable via repo.can_assign")
      CheckRepositoryAssignee._apply_at(base_url, "old", "r", "alice", creds)
        .next[None](this~_after_redirect(h))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_redirect(h: TestHelper, result: req.BoolOrError) =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_true(ok, "expected 301 redirect to resolve to true")
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected true after 301 redirect, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestNullRepositoryPushedAt is UnitTest
  fun name(): String => "repo-lists/null-pushed-at-fails-page"

  fun ref apply(h: TestHelper) =>
    let bad = _TestRepositoryJSON("empty").update("pushed_at", None)
    let data = JSONArray.push(_TestRepositoryJSON("ok")).push(bad)
    let p = Promise[(PaginatedList[Repository] | req.RequestError)]
    h.long_test(2_000_000_000)
    p.next[None](
      {(result: (PaginatedList[Repository] | req.RequestError)) =>
        h.assert_true(result is req.ConversionFailed)
        h.complete(true)
      })
    let converter =
      PaginatedListJSONConverter[Repository](RepositoryJSONConverter)
    PaginatedResultReceiver[Repository](p, converter)
      .success(JSONNav(data), "", _TestDummyCredentials(h))

class \nodoc\ _TestAssigneeURLValidBoundaries is UnitTest
  fun name(): String => "repo-lists/assignee-url-valid-boundaries"

  fun ref apply(h: TestHelper) =>
    for ok in ["a"; "ab"; ".a"; "a."; "..."; "a.b"].values() do
      match \exhaustive\ _AssigneeURL("https://example.invalid", ok, ok, ok)
      | let u: String =>
        let expected: String =
          "https://example.invalid/repos/" + ok + "/" + ok +
            "/assignees/" + ok
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid _AssigneeURL for " + ok + ": " + e.message())
      end
      match \exhaustive\ _AssigneeURL.expand_template(
        "https://example.invalid/mock/assignees{/user}", ok)
      | let u: String =>
        h.assert_eq[String](
          "https://example.invalid/mock/assignees/" + ok, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid template for " + ok + ": " + e.message())
      end
    end

class \nodoc\ iso _TestInvalidAssigneeError is UnitTest
  let _name: String
  let _invoke: {(req.Credentials): Promise[req.BoolOrError]} val
  let _expected: String

  new iso create(
    name': String,
    invoke: {(req.Credentials): Promise[req.BoolOrError]} val,
    expected: String = "Assignee cannot be empty, \".\", or \"..\"")
  =>
    _name = name'
    _invoke = invoke
    _expected = expected

  fun name(): String => _name

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let expected = _expected
    _invoke(_TestDummyCredentials(h)).next[None](
      {(result: req.BoolOrError) =>
        match \exhaustive\ result
        | let e: req.InvalidURL =>
          h.assert_eq[String](expected, e.message())
          h.complete(true)
        | let e: req.RequestError =>
          h.fail("Expected InvalidURL, got: " + e.message())
          h.complete(false)
        | let b: Bool =>
          h.fail("Expected InvalidURL, got Bool: " + b.string())
          h.complete(false)
        end
      })
