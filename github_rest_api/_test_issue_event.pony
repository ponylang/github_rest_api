use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _IssueEventTests
  fun entry(node: String): JSONObject =>
    JSONObject
      .update("id", I64(7000000001))
      .update("node_id", node)
      .update("url", "event-url")
      .update("event", "future")
      .update("created_at", "time")
      .update("actor", _TestUserJSON("bot"))
      .update("commit_id", None)
      .update("commit_url", None)

  fun tests(test: PonyTest) =>
    repository_tests(test)
    test(_TestIssueEvents)
    test(_TestIssueEventInvalid)
    test(_TestIssueEventResponse("54305", 200))
    test(_TestIssueEventResponse("54306", 200, true))
    test(_TestIssueEventResponse("54307", 404))
    for (role, login, port) in
      [ ("actor", "bot", "54308"); ("assignee", "owner", "54309")
        ("assigner", "admin", "54310") ].values()
    do
      test(_TestOperationRequestLine[PaginatedList[Repository]](
        "issue-events/credentials/" + role,
        port,
        "GET /users/login_" + login + "/repos HTTP/1.1",
        {(base_url: String, creds: req.Credentials)(role)
          : Promise[(PaginatedList[Repository] | req.RequestError)]
        =>
          try
            let data = _IssueEventTests.entry("node")
              .update("assignee", _TestUserJSON("owner"))
              .update("assigner", _TestUserJSON("admin"))
            let item = IssueEventJSONConverter(JSONNav(data), creds)?
            let user =
              match role
              | "actor" => item.user
              | "assignee" => item.assignee as User
              | "assigner" => item.assigner as User
              else error
              end
            user._get_repos_at(base_url)
          else
            Promise[(PaginatedList[Repository] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val where authenticated = true))
    end
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[IssueEvent]](
        "issue-events/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
        =>
          GetIssueEvents._apply_at("https://x", owner, repo, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[IssueEvent]](
      "issue-events/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        GetIssueEvents._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[IssueEvent]](
        "issue-events/" + label,
        "Expected an events URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
        =>
          try
            let data = _IssueWriteResponse.json("https://x", "open")
              .update("events_url", "https://x/events" + suffix)
            IssueJSONConverter(JSONNav(data), creds)?.get_events()
          else
            Promise[(PaginatedList[IssueEvent] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestFollowsNextPage[IssueEvent](
      "issue-events/follows-next-page",
      "54304",
      JSONArray.push(entry("first")).print(),
      JSONArray.push(entry("second")).print(),
      "first",
      "second",
      {(item: IssueEvent): String => item.node_id } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        GetIssueEvents._apply_at(base_url, "o", "r", 7, creds)
      } val where authenticated = true))

  fun repository_tests(test: PonyTest) =>
    test(_TestIssueEventIssue)
    test(_TestIssueEventResponse("54405", 200 where repository = true))
    test(_TestIssueEventResponse("54406", 404 where repository = true))
    for (port, is_repo) in [("54407", true); ("54408", false)].values() do
      test(_TestIssueEventResponse(
        port, 200 where repository = is_repo, bad_issue = true))
    end
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "repository-issue-events/credentials",
      "54409",
      "GET /events HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        try
          let data = _IssueEventTests.entry("node")
            .update("issue", _IssueWriteResponse.json(base_url, "open"))
          let item = IssueEventJSONConverter(JSONNav(data), creds)?
          let issue = item.issue as Issue
          issue.get_events()
        else
          Promise[(PaginatedList[IssueEvent] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[IssueEvent]](
        "repository-issue-events/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
        =>
          GetRepositoryIssueEvents._apply_at("https://x", owner, repo, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[IssueEvent]](
      "repository-issue-events/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        GetRepositoryIssueEvents._apply_at("https://bad{", "o", "r", creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[IssueEvent]](
        "repository-issue-events/" + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
        =>
          try
            let base: String = "https://x" + suffix
            let repo = _WorkflowDispatchTests.repo(base, creds)?
            repo.get_issue_events()
          else
            Promise[(PaginatedList[IssueEvent] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestFollowsNextPage[IssueEvent](
      "repository-issue-events/follows-next-page",
      "54404",
      JSONArray.push(entry("first")).print(),
      JSONArray.push(entry("second")).print(),
      "first",
      "second",
      {(item: IssueEvent): String => item.node_id } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        GetRepositoryIssueEvents._apply_at(base_url, "o", "r", creds)
      } val where authenticated = true))

class \nodoc\ iso _TestIssueEventIssue is UnitTest
  fun name(): String => "repository-issue-events/issue"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let convert = IssueEventJSONConverter
    let base = _IssueEventTests.entry("node")
    h.assert_true(convert(JSONNav(base), creds)?.issue is None)
    let empty = base.update("issue", None)
    h.assert_true(convert(JSONNav(empty), creds)?.issue is None)
    let data = _IssueWriteResponse.json("https://x", "open")
    let full = base.update("issue", data)
    let item = convert(JSONNav(full), creds)?
    let issue = item.issue as Issue
    h.assert_eq[I64](7358712786, issue.id)
    h.assert_eq[I64](42, issue.number)
    h.assert_eq[String]("server open", issue.title)
    _TestRejectsMalformed(
      h,
      convert,
      base,
      [("issue", false); ("issue", data.update("number", "42"))])

class \nodoc\ iso _TestIssueEvents is UnitTest
  fun name(): String => "issue-events/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let convert = IssueEventJSONConverter
    let base = _IssueEventTests.entry("node")
    let minimal = convert(JSONNav(base), creds)?
    h.assert_eq[I64](7000000001, minimal.id)
    h.assert_eq[String]("node", minimal.node_id)
    h.assert_eq[String]("event-url", minimal.url)
    h.assert_eq[String]("future", minimal.event)
    h.assert_eq[String]("time", minimal.created_at)
    h.assert_eq[String]("login_bot", minimal.user.login)
    h.assert_true(minimal.commit_id is None)
    h.assert_true(minimal.commit_url is None)
    let empty = base
      .update("label", None)
      .update("assignee", None)
      .update("assigner", None)
      .update("milestone", None)
      .update("rename", None)
    for item in [minimal; convert(JSONNav(empty), creds)?].values() do
      h.assert_true(item.label is None)
      h.assert_true(item.assignee is None)
      h.assert_true(item.assigner is None)
      h.assert_true(item.milestone_title is None)
      h.assert_true(item.rename is None)
    end
    let details = base
      .update("commit_id", "sha")
      .update("commit_url", "commit-url")
      .update("label", JSONObject.update("name", "bug").update("color", "abc"))
      .update("assignee", _TestUserJSON("owner"))
      .update("assigner", _TestUserJSON("admin"))
      .update("milestone", JSONObject.update("title", "next"))
      .update("rename", JSONObject.update("from", "old").update("to", "new"))
    let event = convert(JSONNav(details), creds)?
    h.assert_eq[String]("sha", event.commit_id as String)
    h.assert_eq[String]("commit-url", event.commit_url as String)
    let snapshot = event.label as IssueEventLabel
    h.assert_eq[String]("bug", snapshot.name)
    h.assert_eq[String]("abc", snapshot.color)
    h.assert_eq[String]("login_owner", (event.assignee as User).login)
    h.assert_eq[String]("login_admin", (event.assigner as User).login)
    h.assert_eq[String]("next", event.milestone_title as String)
    let rename = event.rename as IssueEventRename
    h.assert_eq[String]("old", rename.previous_title)
    h.assert_eq[String]("new", rename.new_title)

class \nodoc\ iso _TestIssueEventInvalid is UnitTest
  fun name(): String => "issue-events/invalid"

  fun ref apply(h: TestHelper) =>
    let base = _IssueEventTests.entry("node")
    _TestRequiredFields(
      h,
      IssueEventLabelJSONConverter,
      JSONObject.update("name", "bug").update("color", "abc"),
      ["name"; "color"])
    _TestRequiredFields(
      h,
      IssueEventRenameJSONConverter,
      JSONObject.update("from", "old").update("to", "new"),
      ["from"; "to"])
    _TestRequiredFields(
      h,
      IssueEventJSONConverter,
      base,
      [ "id"; "node_id"; "url"; "event"; "created_at"; "actor"
        "commit_id"; "commit_url" ])
    let invalid: Array[(String, JSONValue)] val =
      [ ("id", "123"); ("node_id", None); ("event", false)
        ("url", None); ("created_at", I64(1)); ("actor", None)
        ("commit_id", true); ("commit_url", false)
        ("label", JSONObject.update("name", "bug"))
        ("assignee", JSONObject); ("assigner", false)
        ("milestone", JSONObject)
        ("milestone", JSONObject.update("title", I64(1)))
        ("rename", JSONObject.update("to", "new")) ]
    _TestRejectsMalformed(h, IssueEventJSONConverter, base, invalid)

class \nodoc\ iso _TestIssueEventResponse is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool
  let _repository: Bool
  let _bad_issue: Bool

  new iso create(
    port: String,
    status: U16,
    malformed: Bool = false,
    repository: Bool = false,
    bad_issue: Bool = false)
  =>
    _port = port
    _status = status
    _malformed = malformed
    _repository = repository
    _bad_issue = bad_issue

  fun name(): String =>
    let prefix = if _repository then "repository-" else "" end
    let suffix =
      if _bad_issue then "/bad-issue"
      elseif _malformed then "/malformed"
      else ""
      end
    prefix + "issue-events/" + _status.string() + suffix

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let source: (Issue | Repository) =
      if _repository then _WorkflowDispatchTests.repo(url, creds)?
      else _IssueAssigneeTests.issue(url, creds)?
      end
    let path = if _repository then "/mock/issues/events" else "/events" end
    let bad_issue = _bad_issue
    let status = _status
    let malformed = _malformed or bad_issue
    let responder: _Responder =
      {(request: String): String =>
        if not request.at("GET " + path + " HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let body: String val =
          if malformed then
            let item = _IssueEventTests.entry("node")
            let broken =
              if bad_issue then item.update("issue", JSONObject)
              else item.update("actor", None)
              end
            JSONArray.push(item).push(broken).print()
          else
            "[]"
          end
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, malformed) =>
          let events =
            match \exhaustive\ source
            | let issue: Issue => issue.get_events()
            | let repo: Repository => repo.get_issue_events()
            end
          events.next[None](
            {(result: (PaginatedList[IssueEvent] | req.RequestError))
            =>
              match result
              | let page: PaginatedList[IssueEvent]
                if (status == 200) and not malformed
              =>
                h.assert_eq[USize](0, page.results.size())
                h.assert_true(page.next_page() is None)
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status == 404 =>
                _TestAssertRequestError(
                  h, req.UnexpectedStatus(404, "oops"), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
