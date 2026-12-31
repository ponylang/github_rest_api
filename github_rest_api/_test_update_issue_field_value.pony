use ct = "constrained_types"
use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _UpdateIssueFieldValueTests
  fun tests(test: PonyTest) =>
    test(_TestIssueFieldFloat)
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[Array[IssueFieldValue] val](
        "update-issue-field-value/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[IssueFieldValuesOrError]
        =>
          UpdateIssueFieldValue(owner, repo, 7, 42, "Low", creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[Array[IssueFieldValue] val](
      "update-issue-field-value/template",
      {(creds: req.Credentials): Promise[IssueFieldValuesOrError] =>
        UpdateIssueFieldValue._apply_at(
          "https://bad{", "o", "r", 7, 42, "Low", creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[Array[IssueFieldValue] val](
        "update-issue-field-value/" + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[IssueFieldValuesOrError] =>
          try
            _IssueAssigneeTests.issue("https://x" + suffix, creds)?
              .update_field_value(42, "Low")
          else
            Promise[IssueFieldValuesOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end
    let field = _IssueFieldValueTests.entry("first")
    let other = _IssueFieldValueTests.entry("second")
      .update("issue_field_id", I64(123))
      .update("value", "unchanged")
      .update("data_type", "text")
    let first = JSONArray.push(field)
    test(_TestFieldUpdateResponse(
      "54108", "fields", first.push(other).print()))
    test(_TestFieldUpdateResponse("54109", "empty", "[]"))
    test(_TestFieldUpdateResponse(
      "54110", "null", first.push(other.update("value", None)).print()))
    test(_TestFieldUpdateResponse(
      "54113", "null-entry", first.push(None).print()))
    test(_TestFieldUpdateResponse("54111", "object", "{}"))
    test(_TestFieldUpdateResponse("54112", "422", "bad field"))

class \nodoc\ iso _TestIssueFieldFloat is UnitTest
  fun name(): String => "update-issue-field-value/float"

  fun ref apply(h: TestHelper) ? =>
    for value in [F64(0); F64(-1.25); F64(1e308)].values() do
      let number = MakeIssueFieldFloat(value) as IssueFieldFloat
      h.assert_eq[F64](value, number())
    end
    let inf: F64 = F64(1e308) * F64(10)
    for value in [inf; -inf; inf - inf].values() do
      match \exhaustive\ MakeIssueFieldFloat(value)
      | let failure: ct.ValidationFailure =>
        h.assert_true(failure.errors().size() > 0)
      | let number: IssueFieldFloat => h.fail("Accepted a non-finite number")
      end
    end

class \nodoc\ iso _TestFieldUpdateResponse is UnitTest
  let _port: String
  let _case: String
  let _body: String

  new iso create(port: String, case': String, body: String) =>
    _port = port
    _case = case'
    _body = body

  fun name(): String => "update-issue-field-value/" + _case

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let scenario = _case
    let status =
      if scenario == "422" then "422 Unprocessable Entity" else "200 OK" end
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
          UpdateIssueFieldValue._apply_at(
            url, "o", "r", 42, 7000000001, "High", creds)
            .next[None]({(result: IssueFieldValuesOrError) =>
              match (scenario, result)
              | ("fields", let fields: Array[IssueFieldValue] val) =>
                h.assert_eq[USize](2, fields.size())
                try
                  h.assert_eq[String]("first", fields(0)?.node_id)
                  h.assert_eq[String]("second", fields(1)?.node_id)
                  h.assert_eq[I64](6000000002, fields(0)?.value as I64)
                  h.assert_eq[String]("unchanged", fields(1)?.value as String)
                else h.fail("Missing fields")
                end
              | ("empty", let items: Array[IssueFieldValue] val) =>
                h.assert_eq[USize](0, items.size())
              | ("422", let e: req.UnexpectedStatus) =>
                _TestAssertRequestError(
                  h, req.UnexpectedStatus(422, "bad field"), e)
              | ("fields", _) | ("empty", _) | ("422", _) =>
                h.fail("Unexpected result for " + scenario)
              | (_, req.ConversionFailed) => None
              else h.fail("Expected a conversion error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
