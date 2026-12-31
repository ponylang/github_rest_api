use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _IssueFieldValueTests
  fun entry(node: String): JSONObject =>
    JSONObject
      .update("issue_field_id", I64(7000000001))
      .update("node_id", node)
      .update("data_type", "single_select")
      .update("value", I64(6000000002))

  fun option(id: I64, name: String): JSONObject =>
    JSONObject.update("id", id).update("name", name).update("color", "pink")

  fun tests(test: PonyTest) =>
    test(_TestIssueFieldValues)
    test(_TestIssueFieldInvalid)
    test(_TestIssueFieldResponse("53905", 200))
    test(_TestIssueFieldResponse("53906", 200, true))
    test(_TestIssueFieldResponse("53907", 404))
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[IssueFieldValue]](
        "issue-field-values/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
        =>
          GetIssueFieldValues._apply_at("https://x", owner, repo, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[IssueFieldValue]](
      "issue-field-values/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
      =>
        GetIssueFieldValues._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[IssueFieldValue]](
        "issue-field-values/" + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
        =>
          try
            _IssueAssigneeTests.issue("https://x" + suffix, creds)?
              .get_field_values()
          else
            Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestFollowsNextPage[IssueFieldValue](
      "issue-field-values/follows-next-page",
      "53904",
      JSONArray.push(entry("first")).print(),
      JSONArray.push(entry("second")).print(),
      "first",
      "second",
      {(field: IssueFieldValue): String => field.node_id } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
      =>
        GetIssueFieldValues._apply_at(base_url, "o", "r", 7, creds)
      } val where authenticated = true))

class \nodoc\ iso _TestIssueFieldValues is UnitTest
  fun name(): String => "issue-field-values/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let convert = IssueFieldValueJSONConverter
    let base = _IssueFieldValueTests.entry("node")
    let minimal = convert(JSONNav(base), creds)?
    h.assert_true(minimal.issue_field_name is None)
    h.assert_true(minimal.single_select_option is None)
    h.assert_true(minimal.multi_select_options is None)
    let high = _IssueFieldValueTests.option(6000000002, "High")
    let single = base
      .update("issue_field_name", "Priority")
      .update("single_select_option", high)
    let field = convert(JSONNav(single), creds)?
    h.assert_eq[I64](7000000001, field.issue_field_id)
    h.assert_eq[String]("node", field.node_id)
    h.assert_eq[String]("single_select", field.data_type)
    h.assert_eq[I64](6000000002, field.value as I64)
    h.assert_eq[String]("Priority", field.issue_field_name as String)
    let option = field.single_select_option as IssueFieldOption
    h.assert_eq[I64](6000000002, option.id)
    h.assert_eq[String]("High", option.name)
    h.assert_eq[String]("pink", option.color)

    let multi = base
      .update("data_type", "multi_select")
      .update("value", "High,Low")
      .update("single_select_option", None)
      .update("multi_select_options", None)
    let absent = convert(JSONNav(multi), creds)?
    h.assert_true(absent.single_select_option is None)
    h.assert_true(absent.multi_select_options is None)
    let empty = multi.update("multi_select_options", JSONArray)
    let options = convert(JSONNav(empty), creds)?.multi_select_options
    h.assert_eq[USize](0, (options as Array[IssueFieldOption] val).size())
    let pair = JSONArray.push(high).push(_IssueFieldValueTests.option(2, "Low"))
    let both = multi.update("multi_select_options", pair)
    let selected = convert(JSONNav(both), creds)?
    h.assert_eq[String]("multi_select", selected.data_type)
    h.assert_eq[String]("High,Low", selected.value as String)
    let list = selected.multi_select_options as Array[IssueFieldOption] val
    h.assert_eq[USize](2, list.size())
    h.assert_eq[String]("High", list(0)?.name)
    h.assert_eq[String]("Low", list(1)?.name)
    for (kind, text) in
      [ ("date", "2026-01-01"); ("text", ""); ("future", "new")
        ("number", "unparsed") ].values()
    do
      let item = base.update("data_type", kind).update("value", text)
      let converted = convert(JSONNav(item), creds)?
      h.assert_eq[String](kind, converted.data_type)
      h.assert_eq[String](text, converted.value as String)
    end
    let number = base.update("data_type", "number").update("value", F64(1.5))
    h.assert_eq[F64](1.5, convert(JSONNav(number), creds)?.value as F64)

class \nodoc\ iso _TestIssueFieldInvalid is UnitTest
  fun name(): String => "issue-field-values/invalid"

  fun ref apply(h: TestHelper) =>
    let base = _IssueFieldValueTests.entry("node")
    let option = _IssueFieldValueTests.option(6000000002, "High")
    _TestRequiredFields(
      h,
      IssueFieldOptionJSONConverter,
      option,
      ["id"; "name"; "color"])
    _TestRequiredFields(
      h,
      IssueFieldValueJSONConverter,
      base,
      ["issue_field_id"; "node_id"; "data_type"; "value"])
    let invalid: Array[(String, JSONValue)] val =
      [ ("issue_field_id", "123"); ("node_id", None); ("data_type", false)
        ("value", None); ("value", true); ("value", JSONArray)
        ("value", JSONObject); ("issue_field_name", None)
        ("issue_field_name", I64(1)); ("single_select_option", true)
        ("single_select_option", option.update("color", false))
        ("multi_select_options", option)
        ("multi_select_options", JSONArray.push(option).push(None)) ]
    _TestRejectsMalformed(h, IssueFieldValueJSONConverter, base, invalid)

class \nodoc\ iso _TestIssueFieldResponse is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "issue-field-values/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let issue = _IssueAssigneeTests.issue(url, creds)?
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        let path = "/issues/42/issue-field-values"
        if not request.at("GET " + path + " HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let body: String val =
          if malformed then
            let field = _IssueFieldValueTests.entry("node")
            JSONArray.push(field).push(field.update("value", None)).print()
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
          issue.get_field_values()
            .next[None](
              {(result: (PaginatedList[IssueFieldValue] | req.RequestError))
              =>
                match result
                | let page: PaginatedList[IssueFieldValue]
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
