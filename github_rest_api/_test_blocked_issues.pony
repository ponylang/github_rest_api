use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _BlockedIssueTests
  fun tests(test: PonyTest) =>
    for (name, owner, repo) in
      [("Owner", "", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[Issue]](
        "blocked-issues/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[Issue] | req.RequestError)]
        =>
          GetBlockedIssues._apply_at("https://x", owner, repo, 7, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[Issue]](
      "blocked-issues/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetBlockedIssues._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    for (label, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[Issue]](
        "blocked-issues/" + label,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[Issue] | req.RequestError)]
        =>
          try
            _IssueAssigneeTests.issue("https://x" + suffix, creds)?
              .get_blocked_issues()
          else
            Promise[(PaginatedList[Issue] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val))
    end
    test(_TestFollowsNextPage[Issue](
      "blocked-issues/follows-next-page",
      "52904",
      JSONArray.push(_IssueWriteResponse.json("https://x/a", "open")).print(),
      JSONArray.push(_IssueWriteResponse.json("https://x/b", "closed")).print(),
      "https://x/a/42",
      "https://x/b/42",
      {(blocked: Issue): String =>
        blocked.repository_url + "/" + blocked.number.string()
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          GetBlockedIssues._apply_at(
            base_url, "o", "r", 7, creds, MakePerPage(1) as PerPage)
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val
      where
        authenticated = true,
        next_path =
          "/repositories/123/issues/7/dependencies/blocking" +
            "?per_page=1&page=2"))
    test(_TestBlockedIssueResponse("52905", false))
    test(_TestBlockedIssueResponse("52906", true))

class \nodoc\ iso _TestBlockedIssueResponse is UnitTest
  let _port: String
  let _malformed: Bool

  new iso create(port: String, malformed: Bool) =>
    _port = port
    _malformed = malformed

  fun name(): String =>
    if _malformed then "blocked-issues/malformed"
    else "blocked-issues/credentials"
    end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_block")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let base = _TestURL(_TestHost(), _port, "")
    let malformed = _malformed
    let blocked = _IssueWriteResponse.json(base + "/repos/o/other", "open")
    let items = JSONArray.push(blocked)
    let body: String =
      if malformed then items.push(blocked.update("user", None)).print()
      else items.print()
      end
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_block\r\n") then
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at(
          "GET /repos/o/r/issues/7/dependencies/blocking HTTP/1.1\r\n")
        then
          return "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
            "\r\n\r\n" + body
        end
        if request.at(
          "GET /repos/o/other/issues/42/dependencies/blocking HTTP/1.1\r\n")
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
          GetBlockedIssues._apply_at(base, "o", "r", 7, creds)
            .next[None]({(result: (PaginatedList[Issue] | req.RequestError)) =>
              match result
              | req.ConversionFailed if malformed => h.complete(true)
              | let page: PaginatedList[Issue] if not malformed =>
                try
                  let issue = page.results(0)?
                  issue.get_blocked_issues()
                    .next[None](_BlockedIssueLeaf~apply(h))
                else
                  h.fail("Expected one blocked issue")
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

primitive \nodoc\ _BlockedIssueLeaf
  fun apply(h: TestHelper, result: (PaginatedList[Issue] | req.RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Issue] =>
      h.assert_eq[USize](0, page.results.size())
    | let e: req.RequestError => h.fail(e.message())
    end
    h.complete(true)
