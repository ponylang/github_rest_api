use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _OrganizationIssueFieldTests
  fun field(name: String): JSONObject =>
    JSONObject
      .update("id", I64(7000000001))
      .update("name", name)
      .update("node_id", "node")
      .update("data_type", "future")

  fun option(): JSONObject =>
    JSONObject.update("id", I64(5000000002)).update("name", "Low")

  fun tests(test: PonyTest) =>
    test(_TestOrganizationIssueFields)
    test(_TestOrganizationIssueFieldsInvalid)
    test(_TestInvalidPathSegmentError[Array[OrganizationIssueField] val](
      "organization-issue-fields/org",
      "Organization cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[OrganizationIssueFieldsOrError] =>
        GitHub(creds).get_org_issue_fields("..")
      } val))
    test(_TestInvalidWriteTemplate[Array[OrganizationIssueField] val](
      "organization-issue-fields/template",
      {(creds: req.Credentials): Promise[OrganizationIssueFieldsOrError] =>
        GetOrganizationIssueFields._apply_at("https://bad{", "o", creds)
      } val))
    let first = JSONArray.push(field("Priority"))
    test(_TestOrgFieldsResponse(
      "54001", "fields", first.push(field("Review Level")).print()))
    test(_TestOrgFieldsResponse("54002", "empty", "[]"))
    test(_TestOrgFieldsResponse("54003", "null", first.push(None).print()))
    test(_TestOrgFieldsResponse("54004", "object", "{}"))
    test(_TestOrgFieldsResponse("54005", "401", "oops"))

class \nodoc\ iso _TestOrganizationIssueFields is UnitTest
  fun name(): String => "organization-issue-fields/convert"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let convert = OrganizationIssueFieldJSONConverter
    let base = _OrganizationIssueFieldTests.field("Priority")
    let minimal = convert(JSONNav(base), creds)?
    h.assert_eq[I64](7000000001, minimal.id)
    h.assert_eq[String]("node", minimal.node_id)
    h.assert_eq[String]("Priority", minimal.name)
    h.assert_eq[String]("future", minimal.data_type)
    h.assert_true(minimal.description is None)
    h.assert_true(minimal.visibility is None)
    h.assert_true(minimal.options is None)
    h.assert_true(minimal.created_at is None)
    h.assert_true(minimal.updated_at is None)
    let absent = base.update("options", None).update("description", None)
    let nullable = convert(JSONNav(absent), creds)?
    h.assert_true(nullable.options is None)
    h.assert_true(nullable.description is None)
    let empty = convert(JSONNav(base.update("options", JSONArray)), creds)?
    let choices = empty.options as Array[OrganizationIssueFieldOption] val
    h.assert_eq[USize](0, choices.size())
    let opt = _OrganizationIssueFieldTests.option()
    let low = opt
      .update("priority", I64(3))
      .update("description", "Can wait")
      .update("color", "green")
      .update("created_at", "a")
      .update("updated_at", "b")
    let high = opt.update("name", "High").update("priority", I64(1))
    let full = base
      .update("data_type", "single_select")
      .update("options", JSONArray.push(low).push(high))
      .update("description", "Order")
      .update("visibility", "new")
      .update("created_at", "c")
      .update("updated_at", "d")
    let field = convert(JSONNav(full), creds)?
    h.assert_eq[String]("single_select", field.data_type)
    h.assert_eq[String]("Order", field.description as String)
    h.assert_eq[String]("new", field.visibility as String)
    h.assert_eq[String]("c", field.created_at as String)
    h.assert_eq[String]("d", field.updated_at as String)
    let list = field.options as Array[OrganizationIssueFieldOption] val
    h.assert_eq[USize](2, list.size())
    let first = list(0)?
    h.assert_eq[I64](5000000002, first.id)
    h.assert_eq[String]("Low", first.name)
    h.assert_eq[I64](3, first.priority as I64)
    h.assert_eq[String]("Can wait", first.description as String)
    h.assert_eq[String]("green", first.color as String)
    h.assert_eq[String]("a", first.created_at as String)
    h.assert_eq[String]("b", first.updated_at as String)
    h.assert_eq[String]("High", list(1)?.name)
    let blank = opt
      .update("color", None)
      .update("priority", None)
      .update("description", None)
    for obj in [opt; blank].values() do
      let o = OrganizationIssueFieldOptionJSONConverter(JSONNav(obj), creds)?
      h.assert_true(o.description is None)
      h.assert_true(o.color is None)
      h.assert_true(o.priority is None)
      h.assert_true(o.created_at is None)
      h.assert_true(o.updated_at is None)
    end

class \nodoc\ iso _TestOrganizationIssueFieldsInvalid is UnitTest
  fun name(): String => "organization-issue-fields/invalid"

  fun ref apply(h: TestHelper) =>
    let base = _OrganizationIssueFieldTests.field("Priority")
    let opt = _OrganizationIssueFieldTests.option()
    let fields = OrganizationIssueFieldJSONConverter
    let options = OrganizationIssueFieldOptionJSONConverter
    _TestRequiredFields(h, fields, base, ["id"; "node_id"; "name"; "data_type"])
    _TestRequiredFields(h, options, opt, ["id"; "name"])
    let bad: Array[(String, JSONValue)] val =
      [ ("id", "2"); ("name", true); ("description", true)
        ("created_at", None); ("updated_at", None) ]
    _TestRejectsMalformed(h, fields, base, bad)
    _TestRejectsMalformed(h, options, opt, bad)
    _TestRejectsMalformed(
      h,
      fields,
      base,
      [ ("data_type", false); ("visibility", None); ("node_id", None)
        ("options", opt); ("options", JSONArray.push(opt).push(None)) ])
    _TestRejectsMalformed(h, options, opt, [("color", true); ("priority", "1")])

class \nodoc\ iso _TestOrgFieldsResponse is UnitTest
  let _port: String
  let _case: String
  let _body: String

  new iso create(port: String, case': String, body: String) =>
    _port = port
    _case = case'
    _body = body

  fun name(): String => "organization-issue-fields/" + _case

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let scenario = _case
    let status = if scenario == "401" then "401 Unauthorized" else "200 OK" end
    let body = _body
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 " + status + "\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, scenario) =>
          GetOrganizationIssueFields._apply_at(url, "o", creds)
            .next[None]({(result: OrganizationIssueFieldsOrError) =>
              match (scenario, result)
              | ("fields", let fields: Array[OrganizationIssueField] val) =>
                h.assert_eq[USize](2, fields.size())
                try
                  h.assert_eq[String]("Priority", fields(0)?.name)
                  h.assert_eq[String]("Review Level", fields(1)?.name)
                else h.fail("Missing fields")
                end
              | ("empty", let items: Array[OrganizationIssueField] val) =>
                h.assert_eq[USize](0, items.size())
              | ("401", let e: req.UnexpectedStatus) =>
                _TestAssertRequestError(h, req.UnexpectedStatus(401, "oops"), e)
              | ("fields", _) | ("empty", _) | ("401", _) =>
                h.fail("Unexpected result for " + scenario)
              | (_, req.ConversionFailed) => None
              else h.fail("Expected a conversion error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
