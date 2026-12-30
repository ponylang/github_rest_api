use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _IssueWriteTests
  fun tests(test: PonyTest) =>
    test(_TestIssueWriteWorkflow)
    test(_TestInvalidWriteTemplate[Issue](
      "issue-write/invalid-template/create",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        CreateIssue._apply_at("https://invalid{", "o", "r", "title", creds)
      } val))
    test(_TestInvalidWriteTemplate[Issue](
      "issue-write/invalid-template/update",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at("https://invalid{", "o", "r", 42, creds)
      } val))
    test(_TestInvalidWriteTemplate[Issue](
      "issue-write/invalid-template/repository",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueWriteRepository("https://invalid{", creds)?.create_issue("new")
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ iso _TestInvalidWriteTemplate[A: Any val] is UnitTest
  let _operation: String
  let _call: {(req.Credentials): Promise[(A | req.RequestError)]} val

  new iso create(
    operation: String,
    call: {(req.Credentials): Promise[(A | req.RequestError)]} val)
  =>
    _operation = operation
    _call = call

  fun name(): String => _operation

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    _call(_TestDummyCredentials(h))
      .next[None]({(result: (A | req.RequestError)) =>
        match result
        | let e: req.InvalidURL =>
          h.assert_ne[String]("Unable to parse URL", e.message())
        else h.fail("expected InvalidURL")
        end
        h.complete(true)
      })

primitive \nodoc\ _IssueWriteRepository
  fun apply(base_url: String, creds: req.Credentials): Repository ? =>
    let data = _TestRepositoryJSON("x")
      .update("issues_url", base_url + "/collection{/number}")
    RepositoryJSONConverter(JSONNav(data), creds)?

class \nodoc\ _TestIssueWriteWorkflow is UnitTest
  fun name(): String => "issue-write/create-and-close"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48322"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_issue")?, sslctx)
    let repo = _IssueWriteRepository(base_url, creds)?
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_issue\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("POST /collection HTTP/1.1\r\n") and
          _TestWriteBodyMatches(
            request,
            """
            {"title":"new","body":"text","labels":["bug"],
              "assignees":["x"],"type":"Bug","milestone":4}
            """)
        then
          _IssueWriteResponse(base_url, "201 Created", "open")
        elseif request.at("PATCH /returned HTTP/1.1\r\n") and
          _TestWriteBodyMatches(
            request,
            """
            {"title":"done","body":"fixed","state":"closed","labels":[],
              "assignees":["y"],"type":"Task","milestone":5}
            """)
        then
          _IssueWriteResponse(base_url, "200 OK", "closed")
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
        {()(h, repo) =>
          repo.create_issue("new", "text", ["bug"], ["x"], "Bug", 4)
            .next[None](_CloseCreatedIssue~apply(h))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TestWriteBodyMatches
  fun apply(request: String, expected: String): Bool =>
    try
      let body: String val = request.substring(request.find("\r\n\r\n")? + 4)
      let sent = JSONParser.parse(body) as JSONObject
      let wanted = JSONParser.parse(expected) as JSONObject
      sent.print() == wanted.print()
    else
      false
    end

primitive \nodoc\ _IssueWriteResponse
  fun apply(base_url: String, status: String, state: String): String =>
    let data = json(base_url, state).print()
    "HTTP/1.1 " + status + "\r\nContent-Length: " + data.size().string() +
      "\r\n\r\n" + consume data

  fun json(base_url: String, state: String): JSONObject =>
    JSONObject
      .update("url", base_url + "/returned")
      .update("repository_url", base_url)
      .update("labels_url", base_url + "/labels{/name}")
      .update("comments_url", base_url + "/comments")
      .update("events_url", base_url + "/events")
      .update("html_url", base_url + "/web")
      .update("id", I64(7358712786))
      .update("number", I64(42))
      .update("title", "server " + state)
      .update("user", _TestUserJSON("x"))
      .update("state", state)
      .update("body", "body")
      .update("labels", JSONArray.push(_TestLabelJSON("x")))

primitive \nodoc\ _CloseCreatedIssue
  fun apply(h: TestHelper, result: IssueOrError) =>
    match \exhaustive\ result
    | let issue: Issue =>
      h.assert_eq[String]("server open", issue.title)
      issue.update(
        "done",
        "fixed",
        StateClosed,
        recover val Array[String] end,
        ["y"],
        "Task",
        5).next[None]({(updated: IssueOrError) =>
          match \exhaustive\ updated
          | let closed: Issue =>
            h.assert_eq[String]("server closed", closed.title)
            h.assert_eq[String]("server open", issue.title)
            h.complete(true)
          | let e: req.RequestError =>
            h.fail(e.message())
            h.complete(false)
          end
        })
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end
