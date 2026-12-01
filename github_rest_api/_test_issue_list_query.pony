use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

class \nodoc\ _TestIssueListQueryParamsInclusionRule is UnitTest
  fun name(): String =>
    "issue-list-query-params/inclusion-rule"

  fun ref apply(h: TestHelper) =>
    let sorts: Array[(IssueSort, String)] val =
      [ (SortByCreated, "created")
        (SortByUpdated, "updated")
        (SortByComments, "comments") ]
    let directions: Array[(SortDirection, String)] val =
      [(SortAscending, "asc"); (SortDescending, "desc")]
    let label_values: Array[String] val = [""; "l"]
    let since_values: Array[String] val = [""; "s"]
    let per_page_values: Array[(I64 | None)] val = [None; I64(7)]

    for (sort, sort_value) in sorts.values() do
      for (direction, direction_value) in directions.values() do
        for labels in label_values.values() do
          for since in since_values.values() do
            for per_page in per_page_values.values() do
              let expected =
                recover val
                  let e = String
                  e.append("?state=t&sort=")
                  e.append(sort_value)
                  e.append("&direction=")
                  e.append(direction_value)
                  if labels.size() > 0 then
                    e.append("&labels=l")
                  end
                  if since.size() > 0 then
                    e.append("&since=s")
                  end
                  if per_page isnt None then
                    e.append("&per_page=7")
                  end
                  e
                end
              let actual =
                _IssueListQueryParams(
                  where labels = labels,
                  state = "t",
                  sort = sort,
                  direction = direction,
                  since = since,
                  per_page = per_page)
              h.assert_eq[String](expected, actual)
            end
          end
        end
      end
    end

class \nodoc\ _TestRepositoryGetIssuesSendsQuery is UnitTest
  fun name(): String =>
    "repository/get-issues-sends-query"

  fun ref apply(h: TestHelper) ? =>
    _TestRepositoryGetIssuesQuery(
      h,
      "48119",
      "/repos/o/r/issues?state=closed&sort=comments&direction=asc" +
        "&labels=bug%2Chelp%20wanted" +
        "&since=2024-01-01T00%3A00%3A00Z&per_page=50",
      {(repo: Repository): Promise[(PaginatedList[Issue] | req.RequestError)] =>
        repo.get_issues(
          "bug,help wanted",
          "closed",
          SortByComments,
          SortAscending,
          "2024-01-01T00:00:00Z",
          50)
      } val)?

class \nodoc\ _TestRepositoryGetIssuesDefaultQuery is UnitTest
  fun name(): String =>
    "repository/get-issues-default-query"

  fun ref apply(h: TestHelper) ? =>
    _TestRepositoryGetIssuesQuery(
      h,
      "48120",
      "/repos/o/r/issues?state=open&sort=created&direction=desc",
      {(repo: Repository): Promise[(PaginatedList[Issue] | req.RequestError)] =>
        repo.get_issues()
      } val)?

primitive \nodoc\ _TestRepositoryGetIssuesQuery
  """
  Calls `get_issues` through `call` on a Repository whose `issues_url`
  points at a mock server. The mock server returns an empty list only when
  the request target is `expected_target`. For any other target, it returns
  404 with the request line in the body.
  """
  fun apply(
    h: TestHelper,
    port: String,
    expected_target: String,
    call: {(Repository)
      : Promise[(PaginatedList[Issue] | req.RequestError)]} val)
    ?
  =>
    h.long_test(10_000_000_000)
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let json =
      _TestRepositoryJSON("x")
        .update(
          "issues_url", _TestURL(host, port, "/repos/o/r/issues{/number}"))
    let repo = RepositoryJSONConverter(JSONNav(json), creds)?

    let expected_line: String val = "GET " + expected_target + " HTTP/1.1"
    let responder: _Responder =
      {(request: String)(expected_line): String =>
        let line_end = try request.find("\r\n")? else request.size().isize() end
        let line: String val = request.substring(0, line_end)
        if line == expected_line then
          let body = "[]"
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 404 Not Found\r\n" +
            "Content-Length: " + line.size().string() + "\r\n" +
            "\r\n" +
            line
        end
      } val

    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, repo, call) =>
          call(repo).next[None](
            {(result: (PaginatedList[Issue] | req.RequestError)) =>
              match \exhaustive\ result
              | let pl: PaginatedList[Issue] =>
                h.assert_eq[USize](0, pl.results.size())
                h.complete(true)
              | let e: req.RequestError =>
                h.fail("Request failed: status " + e.status.string() +
                    ", message: " + e.message +
                    ", body: " + e.response_body)
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)
