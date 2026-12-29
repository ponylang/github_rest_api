use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _SubIssueTests
  fun tests(test: PonyTest) =>
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[Issue]](
        "sub-issues/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[Issue] | req.RequestError)]
        =>
          GetSubIssues._apply_at("https://x", owner, repo, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[Issue]](
      "sub-issues/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetSubIssues._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[Issue]](
        "sub-issues/" + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[Issue] | req.RequestError)]
        =>
          try
            _IssueAssigneeTests.issue("https://x" + suffix, creds)?
              .get_sub_issues()
          else
            Promise[(PaginatedList[Issue] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestFollowsNextPage[Issue](
      "sub-issues/follows-next-page",
      "52604",
      JSONArray.push(_IssueWriteResponse.json("https://x/a", "open")).print(),
      JSONArray.push(_IssueWriteResponse.json("https://x/b", "closed")).print(),
      "https://x/a/42",
      "https://x/b/42",
      {(child: Issue): String =>
        child.repository_url + "/" + child.number.string()
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetSubIssues._apply_at(base_url, "o", "r", 7, creds)
      } val where authenticated = true))
    test(_TestSubIssueResponse("52605", false))
    test(_TestSubIssueResponse("52606", true))

class \nodoc\ iso _TestSubIssueResponse is UnitTest
  let _port: String
  let _malformed: Bool

  new iso create(port: String, malformed: Bool) =>
    _port = port
    _malformed = malformed

  fun name(): String =>
    if _malformed then "sub-issues/malformed"
    else "sub-issues/child-credentials"
    end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_child")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let base = _TestURL(_TestHost(), _port, "")
    let malformed = _malformed
    let child = _IssueWriteResponse.json(base + "/repos/o/other", "open")
    let children = JSONArray.push(child)
    let body: String =
      if malformed then children.push(child.update("user", None)).print()
      else children.print()
      end
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_child\r\n") then
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("GET /repos/o/r/issues/7/sub_issues HTTP/1.1\r\n") then
          return "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
            "\r\n\r\n" + body
        end
        if request.at("GET /repos/o/other/issues/42/sub_issues HTTP/1.1\r\n")
        then
          return "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\n[]"
        end
        "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {() =>
          GetSubIssues._apply_at(base, "o", "r", 7, creds)
            .next[None]({(result: (PaginatedList[Issue] | req.RequestError)) =>
              match result
              | req.ConversionFailed if malformed => h.complete(true)
              | let page: PaginatedList[Issue] if not malformed =>
                try
                  let issue = page.results(0)?
                  issue.get_sub_issues().next[None](_SubIssueLeaf~apply(h))
                else
                  h.fail("Expected one sub-issue")
                  h.complete(false)
                end
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              else
                h.fail("Expected a conversion error")
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _SubIssueLeaf
  fun apply(h: TestHelper, result: (PaginatedList[Issue] | req.RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Issue] =>
      h.assert_eq[USize](0, page.results.size())
    | let e: req.RequestError => h.fail(e.message())
    end
    h.complete(true)
