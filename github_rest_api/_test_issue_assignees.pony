use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _IssueAssigneeTests
  fun issue(base: String, creds: req.Credentials): Issue ? =>
    IssueJSONConverter(JSONNav(_IssueWriteResponse.json(base, "open")), creds)?

  fun tests(test: PonyTest) =>
    test(_TestIssueAssignees)
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "issue-assignees/user-credentials",
      "49204",
      "GET /users/login_al/repos HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let data = _IssueWriteResponse.json(base_url, "open")
            .update("assignees", JSONArray.push(_TestUserJSON("al")))
          let issue' = IssueJSONConverter(JSONNav(data), creds)?
          let users = issue'.assignees as Array[User] val
          users(0)?._get_repos_at(base_url)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestInvalidPathSegmentError[Issue](
      "issue-assignees/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueAssignees._apply_at(
          "https://example.invalid", ".", "r", 1, ["x"], creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "issue-assignees/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        RemoveIssueAssignees._apply_at(
          "https://example.invalid", "o", "..", 1, ["x"], creds)
      } val))
    test(_TestInvalidWriteTemplate[Issue](
      "issue-assignees/template",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueAssignees._apply_at(
          "https://bad{", "o", "r", 1, ["x"], creds)
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "issue-assignees/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid?q", creds)?
            .add_assignees(["x"])
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[Issue](
      "issue-assignees/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid#f", creds)?
            .remove_assignees(["x"])
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestAssigneeWrite("49205", true, 201))
    test(_TestAssigneeWrite("49206", false, 200))
    test(_TestAssigneeWrite("49207", true, 200))
    test(_TestAssigneeWrite("49208", false, 201))
    test(_TestAssigneeWrite("49209", true, 422))
    test(_TestAssigneeWrite("49210", false, 200, true))

class \nodoc\ iso _TestIssueAssignees is UnitTest
  fun name(): String => "issue-assignees/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data = _IssueWriteResponse.json("https://example.invalid", "open")
    let convert = IssueJSONConverter
    h.assert_true(convert(JSONNav(data), creds)?.assignees is None)
    let empty = data.update("assignees", JSONArray)
    let unassigned = convert(JSONNav(empty), creds)?
    h.assert_eq[USize](0, (unassigned.assignees as Array[User] val).size())
    let pair = JSONArray.push(_TestUserJSON("z")).push(_TestUserJSON("a"))
    let assigned = data.update("assignees", pair)
    let issue = convert(JSONNav(assigned), creds)?
    let users = issue.assignees as Array[User] val
    h.assert_eq[USize](2, users.size())
    h.assert_eq[String]("login_z", users(0)?.login)
    h.assert_eq[String]("login_a", users(1)?.login)

    let search = PaginatedSearchJSONConverter[Issue](convert)
    let page = JSONObject.update("total_count", I64(1))
      .update("incomplete_results", false)
    let missing = data.update("assignees", None)
    let valid = page.update("items", JSONArray.push(missing))
    let results = search(JSONNav(valid), "", creds)?
    h.assert_true(results.items(0)?.assignees is None)
    let invalid: Array[JSONValue] val =
      [true; JSONArray.push(None); JSONArray.push(JSONObject)]
    for value in invalid.values() do
      let bad = data.update("assignees", value)
      try
        convert(JSONNav(bad), creds)?
        h.fail("accepted malformed assignees")
      end
      try
        let items = JSONArray.push(bad)
        search(JSONNav(page.update("items", items)), "", creds)?
        h.fail("accepted malformed search page")
      end
    end

class \nodoc\ iso _TestAssigneeWrite is UnitTest
  let _port: String
  let _add: Bool
  let _status: U16
  let _malformed: Bool

  new iso create(
    port: String,
    add: Bool,
    status: U16,
    malformed: Bool = false)
  =>
    _port = port
    _add = add
    _status = status
    _malformed = malformed

  fun name(): String =>
    "issue-assignees/" + (if _add then "add/" else "remove/" end) +
      _status.string() + if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_issue")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let issue = _IssueAssigneeTests.issue(url, creds)?
    let add = _add
    let status = _status
    let malformed = _malformed
    let method = if add then "POST" else "DELETE" end
    let assigned =
      if malformed then JSONArray.push(None)
      else JSONArray.push(_TestUserJSON("kept"))
      end
    let body: String val = _IssueWriteResponse.json(url, "open")
      .update("assignees", assigned).print()
    let responder: _Responder =
      {(request: String): String =>
        let length =
          try
            (request.size() - (request.find("\r\n\r\n")? + 4).usize()).string()
          else
            return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
          end
        if request.at(method + " /issues/42/assignees HTTP/1.1\r\n") and
          request.contains("\r\nauthorization: Bearer ghp_issue\r\n") and
          not request.contains("\r\ncontent-type: application/octet-stream") and
          request.contains("\r\ncontent-length: " + length + "\r\n") and
          _TestWriteBodyMatches(request, "{\"assignees\":[\"a\\\"b\",\"x\"]}")
        then
          "HTTP/1.1 " + status.string() + " Test\r\nContent-Length: " +
            body.size().string() + "\r\n\r\n" + body
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, issue, body, add, status, malformed) =>
          let logins: Array[String] val = ["a\"b"; "x"]
          let pending =
            if add then issue.add_assignees(logins)
            else issue.remove_assignees(logins)
            end
          pending.next[None]({(result: IssueOrError) =>
            let success = status == (if add then U16(201) else U16(200) end)
            h.assert_true(issue.assignees is None)
            match result
            | let updated: Issue if success and not malformed =>
              try
                let users = updated.assignees as Array[User] val
                h.assert_eq[USize](1, users.size())
                h.assert_eq[String]("login_kept", users(0)?.login)
              else
                h.fail("missing returned assignee")
              end
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus if not success =>
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
