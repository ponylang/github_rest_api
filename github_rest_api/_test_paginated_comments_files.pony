use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

class \nodoc\ iso _TestFollowsNextPage[A: Any val] is UnitTest
  """
  Calls an operation against a mock server whose first page links to a second
  page with `rel="next"`. Passes when the first page holds `first`, following
  its `next_page()` gives a page that holds `second`, and that page has no next
  page.
  """
  let _name: String
  let _port: String
  let _authenticated: Bool
  let _next_path: String
  let _page1_body: String
  let _page2_body: String
  let _first: String
  let _second: String
  let _value: {(A): String} val
  let _call: {(String, req.Credentials)
    : Promise[(PaginatedList[A] | req.RequestError)]} val

  new iso create(
    name': String,
    port: String,
    page1_body: String,
    page2_body: String,
    first: String,
    second: String,
    value: {(A): String} val,
    call: {(String, req.Credentials)
      : Promise[(PaginatedList[A] | req.RequestError)]} val,
    authenticated: Bool = false,
    next_path: String = "/page2")
  =>
    _next_path = next_path
    _authenticated = authenticated
    _name = name'
    _port = port
    _page1_body = page1_body
    _page2_body = page2_body
    _first = first
    _second = second
    _value = value
    _call = call

  fun name(): String =>
    _name

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let authenticated = _authenticated
    let token = if authenticated then _TestToken("ghp_page")? end
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let base_url = _TestURL(_TestHost(), _port, "")
    let next_path = _next_path
    let page2_url = _TestURL(_TestHost(), _port, next_path)
    let page1_body = _page1_body
    let page2_body = _page2_body
    let first = _first
    let second = _second
    let value = _value
    let call = _call

    let responder: _Responder =
      {(request: String): String =>
        if authenticated and
          not request.contains("\r\nauthorization: Bearer ghp_page\r\n")
        then
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("GET " + next_path + " ") then
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + page2_body.size().string() + "\r\n" +
            "\r\n" +
            page2_body
        else
          "HTTP/1.1 200 OK\r\n" +
            "Link: <" + page2_url + ">; rel=\"next\"\r\n" +
            "Content-Length: " + page1_body.size().string() + "\r\n" +
            "\r\n" +
            page1_body
        end
      } val

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, creds, base_url, first, second, value, call) =>
          call(base_url, creds).next[None](
            {(result: (PaginatedList[A] | req.RequestError))(
              h, first, second, value) =>
              match \exhaustive\ result
              | let page1: PaginatedList[A] =>
                _TestCheckPage[A](h, page1, first, value)
                match \exhaustive\ page1.next_page()
                | let next: Promise[(PaginatedList[A] | req.RequestError)] =>
                  next.next[None](
                    {(result2: (PaginatedList[A] | req.RequestError))(
                      h, second, value) =>
                      match \exhaustive\ result2
                      | let page2: PaginatedList[A] =>
                        _TestCheckPage[A](h, page2, second, value)
                        h.assert_true(
                          page2.next_page() is None,
                          "page 2 should have no next page")
                        h.complete(true)
                      | let e: req.RequestError =>
                        h.fail("page 2 error: " + e.message())
                        h.complete(false)
                      end
                    })
                | None =>
                  h.fail("page 1 should have a next page")
                  h.complete(false)
                end
              | let e: req.RequestError =>
                h.fail("page 1 error: " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TestCheckPage[A: Any val]
  fun apply(
    h: TestHelper,
    page: PaginatedList[A],
    expected: String,
    value: {(A): String} val)
  =>
    try
      h.assert_eq[USize](1, page.results.size())
      h.assert_eq[String](expected, value(page.results(0)?))
    else
      h.fail("page should hold one result")
    end

primitive \nodoc\ _TestPaginatedCommentsFilesTests
  fun tests(test: PonyTest) =>
    test(_TestFollowsNextPage[IssueComment](
      "issue-comments/follows-next-page",
      "48239",
      _TestIssueCommentJSON("first"),
      _TestIssueCommentJSON("second"),
      "body_first",
      "body_second",
      {(c: IssueComment): String => c.body } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        GetIssueComments._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestFollowsNextPage[PullRequestFile](
      "pull-request-files/follows-next-page",
      "48240",
      """[{"filename":"first.pony","status":"added"}]""",
      """[{"filename":"second.pony","status":"modified"}]""",
      "added first.pony",
      "modified second.pony",
      {(f: PullRequestFile): String => f.status + " " + f.filename } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestFile] | req.RequestError)]
      =>
        GetPullRequestFiles._apply_at(base_url, "o", "r", 7, creds)
      } val))

primitive \nodoc\ _TestIssueCommentJSON
  """
  A JSON array holding one issue comment whose field values end in `b`.
  """
  fun apply(b: String): String =>
    JSONArray.push(_TestIssueCommentObjectJSON(b)).print()
