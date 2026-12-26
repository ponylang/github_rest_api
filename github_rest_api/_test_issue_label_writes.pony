use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _LabelWriteIssue
  fun apply(base_url: String, creds: req.Credentials): Issue ? =>
    let json = _IssueWriteResponse.json(base_url, "open")
      .update("labels_url", base_url + "/issues/42/labels{/name}")
    IssueJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _IssueLabelWriteTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[Array[Label] val](
      "issue-label-write/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueLabelsOrError] =>
        AddIssueLabels._apply_at(
          "https://example.invalid", "", "r", 7, ["bug"], creds)
      } val))
    test(_TestInvalidPathSegmentError[Array[Label] val](
      "issue-label-write/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[IssueLabelsOrError] =>
        SetIssueLabels._apply_at(
          "https://example.invalid", "o", "..", 7, ["bug"], creds)
      } val))
    test(_TestInvalidWriteTemplate[Array[Label] val](
      "issue-label-write/invalid-template",
      {(creds: req.Credentials): Promise[IssueLabelsOrError] =>
        RemoveIssueLabel._apply_at("https://bad{", "o", "r", 7, "bug", creds)
      } val))
    test(_TestInvalidWriteTemplate[Array[Label] val](
      "issue-label-write/oo-invalid-template",
      {(creds: req.Credentials): Promise[IssueLabelsOrError] =>
        try
          let json = _IssueWriteResponse.json("https://example.invalid", "open")
            .update("labels_url", "https://example.invalid/labels{")
          IssueJSONConverter(JSONNav(json), creds)?.set_labels(["bug"])
        else
          Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
        end
      } val))
    for (desc, bad) in [("empty", ""); ("dot", "."); ("dotdot", "..")].values()
    do
      test(_TestInvalidLabelName[Array[Label] val](
        "issue-label-write/invalid-name/" + desc,
        {(creds: req.Credentials)(bad): Promise[IssueLabelsOrError] =>
          RemoveIssueLabel._apply_at(
            "https://example.invalid", "o", "r", 7, bad, creds)
        } val))
      test(_TestInvalidLabelName[Array[Label] val](
        "issue-label-write/oo-invalid-name/" + desc,
        {(creds: req.Credentials)(bad): Promise[IssueLabelsOrError] =>
          try
            _LabelWriteIssue("https://example.invalid", creds)?
              .remove_label(bad)
          else
            Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end
    let cases: Array[(String, String, String)] val =
      [ ("repository", "", "/repos/o/r/labels{/name}")
        ("repository-collision", "", "/repos/issues/42/labels{/name}")
        ("other-repository", "", "/repos/o/r/issues/42/labels{/name}")
        ("other-issue", "", "/issues/43/labels{/name}")
        ("collection", "", "/issues/42/labels")
        ("query", "", "/issues/42/labels{?name}")
        ("fragment", "", "/issues/42/labels{#name}")
        ("query-prefix", "?q=", "?q=/issues/42/labels{/name}")
        ("fragment-prefix", "#ignore", "#ignore/issues/42/labels{/name}")
        ("other-variable", "{/other}", "{/other}/issues/42/labels{/name}")
        ("reserved", "", "/issues/42/labels/{+name}") ]
    for (desc, prefix, suffix) in cases.values() do
      test(_TestInvalidLabelName[Array[Label] val](
        "issue-label-write/unsafe-template/" + desc,
        {(creds: req.Credentials)(prefix, suffix)
          : Promise[IssueLabelsOrError]
        =>
          try
            let base = "https://example.invalid"
            let url: String = base + suffix
            let json =
              _IssueWriteResponse.json(base + prefix, "open")
                .update("labels_url", url)
            IssueJSONConverter(JSONNav(json), creds)?.remove_label("bug")
          else
            Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
          end
        } val,
        "Expected repository_url followed by /issues/42" +
          "/labels{/name} without a query, fragment or other variables"))
    end
    let two: String = JSONArray
      .push(_TestLabelJSON("first"))
      .push(_TestLabelJSON("second"))
      .print()
    let bad_item: String =
      JSONArray.push(_TestLabelJSON("ok")).push(None).print()
    test(_TestLabelWriteResponse("48720", "POST", 200, two))
    test(_TestLabelWriteResponse("48721", "PUT", 200, two))
    test(_TestLabelWriteResponse("48722", "DELETE", 200, "[]"))
    test(_TestLabelWriteResponse("48723", "DELETE", 307, two))
    test(_TestLabelWriteResponse("48729", "DELETE", 308, two))
    test(_TestLabelWriteResponse(
      "48730", "PUT", 200, "{}" where malformed = true))
    test(_TestLabelWriteResponse("48724", "DELETE", 302, ""))
    test(_TestLabelWriteResponse("48725", "DELETE", 204, ""))
    test(_TestLabelWriteResponse("48726", "DELETE", 404, "missing"))
    test(_TestLabelWriteResponse(
      "48727", "POST", 200, bad_item where malformed = true))

class \nodoc\ iso _TestLabelWriteResponse is UnitTest
  let _port: String
  let _method: String
  let _status: U16
  let _body: String
  let _malformed: Bool

  new iso create(
    port: String,
    method: String,
    status: U16,
    body: String,
    malformed: Bool = false)
  =>
    _port = port
    _method = method
    _status = status
    _body = body
    _malformed = malformed

  fun name(): String =>
    "issue-label-write/" + _method + "/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_labels")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let issue = _LabelWriteIssue(url, creds)?
    let status = _status
    let body = _body
    let method = _method
    let malformed = _malformed
    let replay = (status == 307) or (status == 308)
    let success = (status == 200) or replay
    let responder: _Responder =
      {(request: String)(status, body, method, replay): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_labels\r\n") then
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        if method == "DELETE" then
          let empty =
            try (request.find("\r\n\r\n")? + 4).usize() == request.size()
            else false
            end
          if not request.at("DELETE ") or not empty then
            return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
          end
          if request.at("DELETE /issues/42/labels/bug HTTP/1.1\r\n") then
            if replay or (status == 302) then
              return "HTTP/1.1 " + status.string() + " Redirect\r\n" +
                "Location: /new/bug\r\nContent-Length: 0\r\n\r\n"
            end
          elseif not request.at("DELETE /new/bug HTTP/1.1\r\n") then
            return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
          end
        end
        let code =
          if replay or (status == 302) then "200" else status.string()
          end
        "HTTP/1.1 " + code + " Response\r\nContent-Length: " +
          body.size().string() + "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, method, status, body, issue, malformed, success) =>
          let p =
            match method
            | "POST" => issue.add_labels(["bug"])
            | "PUT" => issue.set_labels(["bug"])
            else issue.remove_label("bug")
            end
          p.next[None]({(result: IssueLabelsOrError) =>
            match result
            | let labels: Array[Label] val if success and not malformed =>
              if body == "[]" then
                h.assert_eq[USize](0, labels.size())
              else
                h.assert_eq[USize](2, labels.size())
                try
                  h.assert_eq[String]("lname_first", labels(0)?.name)
                  h.assert_eq[String]("lname_second", labels(1)?.name)
                else
                  h.fail("missing label")
                end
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
