use ct = "constrained_types"
use "net"
use "pony_test"
use "promises"
use req = "request"
use ut = "uri/template"

primitive \nodoc\ _OperationRequestLineTests
  """
  Registers a request-line test for each operation primitive, and a test that
  `IssueCommentsURL` builds `api.github.com` URLs.
  """
  fun tests(test: PonyTest) =>
    test(_TestIssueCommentsURLDefaultHost)

    test(_TestOperationRequestLine[Commit](
      "operation-request-line/get-commit",
      "48200",
      "GET /repos/o/r/commits/abc HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CommitOrError] =>
        GetCommit._apply_at(base_url, "o", "r", "abc", creds)
      } val))

    test(_TestOperationRequestLine[Gist](
      "operation-request-line/get-gist",
      "48201",
      "GET /gists/g HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        GetGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/create-gist",
      "48202",
      "POST /gists HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        CreateGist._apply_at(base_url, [("f.txt", "c")], creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/update-gist",
      "48203",
      "PATCH /gists/g HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        UpdateGist._apply_at(
          base_url,
          "g",
          [("f.txt", GistFileEdit("c"))],
          creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-gist",
      "48204",
      "DELETE /gists/g HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-user-gists",
      "48205",
      "GET /gists HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetUserGists._apply_at(base_url, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-public-gists",
      "48206",
      "GET /gists/public HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetPublicGists._apply_at(base_url, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-starred-gists",
      "48207",
      "GET /gists/starred HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetStarredGists._apply_at(base_url, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-username-gists",
      "48208",
      "GET /users/u/gists HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetUsernameGists._apply_at(base_url, "u", creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/get-gist-revision",
      "48209",
      "GET /gists/g/abc HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        GetGistRevision._apply_at(base_url, "g", "abc", creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/fork-gist",
      "48210",
      "POST /gists/g/forks HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        ForkGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-gist-forks",
      "48211",
      "GET /gists/g/forks HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetGistForks._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[GistCommit]](
      "operation-request-line/get-gist-commits",
      "48212",
      "GET /gists/g/commits HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[GistCommit] | req.RequestError)]
      =>
        GetGistCommits._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/star-gist",
      "48213",
      "PUT /gists/g/star HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        StarGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/unstar-gist",
      "48214",
      "DELETE /gists/g/star HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        UnstarGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-gist-star",
      "48215",
      "GET /gists/g/star HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckGistStar._apply_at(base_url, "g", creds)
      } val))

    test(_TestOperationRequestLine[GistComment](
      "operation-request-line/get-gist-comment",
      "48216",
      "GET /gists/g/comments/5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        GetGistComment._apply_at(base_url, "g", 5, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[GistComment]](
      "operation-request-line/get-gist-comments",
      "48217",
      "GET /gists/g/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[GistComment] | req.RequestError)]
      =>
        GetGistComments._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[GistComment](
      "operation-request-line/create-gist-comment",
      "48218",
      "POST /gists/g/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        CreateGistComment._apply_at(base_url, "g", "c", creds)
      } val))
    test(_TestOperationRequestLine[GistComment](
      "operation-request-line/update-gist-comment",
      "48219",
      "PATCH /gists/g/comments/5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        UpdateGistComment._apply_at(base_url, "g", 5, "c", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-gist-comment",
      "48220",
      "DELETE /gists/g/comments/5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteGistComment._apply_at(base_url, "g", 5, creds)
      } val))

    test(_TestOperationRequestLine[Issue](
      "operation-request-line/get-issue",
      "48221",
      "GET /repos/o/r/issues/7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        GetIssue._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-repository-issues/default-query",
      "48222",
      "GET /repos/o/r/issues?state=open&sort=created&direction=desc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetRepositoryIssues._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-repository-issues/all-arguments",
      "48223",
      "GET /repos/o/r/issues?state=closed&sort=comments&direction=asc" +
        "&labels=bug%2Chelp%20wanted" +
        "&since=2024-01-01T00%3A00%3A00Z&per_page=50 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(50)
        | let per_page: PerPage =>
          GetRepositoryIssues._apply_at(
            base_url,
            "o",
            "r",
            creds,
            "bug,help wanted",
            StateClosed,
            SortByComments,
            SortAscending,
            "2024-01-01T00:00:00Z",
            per_page)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.RequestError(
              where message' = "MakePerPage(50) should succeed"))
        end
      } val))

    test(_TestOperationRequestLine[IssueComment](
      "operation-request-line/create-issue-comment",
      "48224",
      "POST /repos/o/r/issues/7/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueCommentOrError]
      =>
        CreateIssueComment._apply_at(base_url, "o", "r", 7, "c", creds)
      } val))
    test(_TestOperationRequestLine[IssueComments](
      "operation-request-line/get-issue-comments",
      "48225",
      "GET /repos/o/r/issues/7/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueCommentsOrError]
      =>
        GetIssueComments._apply_at(base_url, "o", "r", 7, creds)
      } val))

    test(_TestOperationRequestLine[Label](
      "operation-request-line/create-label",
      "48226",
      "POST /repos/o/r/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        CreateLabel._apply_at(base_url, "o", "r", "bug", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-label",
      "48227",
      "DELETE /repos/o/r/labels/bug HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteLabel._apply_at(base_url, "o", "r", "bug", creds)
      } val))

    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/get-pull-request",
      "48228",
      "GET /repos/o/r/pulls/7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        GetPullRequest._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestOperationRequestLine[PullRequestFiles](
      "operation-request-line/get-pull-request-files",
      "48229",
      "GET /repos/o/r/pulls/7/files HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestFilesOrError]
      =>
        GetPullRequestFiles._apply_at(base_url, "o", "r", 7, creds)
      } val))

    test(_TestOperationRequestLine[Release](
      "operation-request-line/create-release",
      "48230",
      "POST /repos/o/r/releases HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        CreateRelease._apply_at(base_url, "o", "r", "v1", "n", "b", creds)
      } val))

    test(_TestOperationRequestLine[Repository](
      "operation-request-line/get-repository",
      "48231",
      "GET /repos/o/r HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[RepositoryOrError] =>
        GetRepository._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-repository-labels",
      "48232",
      "GET /repos/o/r/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetRepositoryLabels._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-organization-repositories",
      "48233",
      "GET /orgs/org/repos HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetOrganizationRepositories._apply_at(base_url, "org", creds)
      } val))

    test(_TestOperationRequestLine[SearchResults[Issue]](
      "operation-request-line/search-issues",
      "48234",
      "GET /search/issues?q=is%3Aopen HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueSearchResultsOrError]
      =>
        SearchIssues._apply_at(base_url, "is:open", creds)
      } val))

class \nodoc\ _TestIssueCommentsURLDefaultHost is UnitTest
  fun name(): String =>
    "issue-comments-url/default-host"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ IssueCommentsURL("o", "r", 7)
    | let u: String =>
      h.assert_eq[String](
        "https://api.github.com/repos/o/r/issues/7/comments", u)
    | let e: ut.URITemplateParseError =>
      h.fail("template failed to parse: " + e.message)
    end

class \nodoc\ iso _TestOperationRequestLine[A: Any val] is UnitTest
  """
  Calls an operation against a mock server that answers every request with
  status 418 and the request line as the body. Every requester reports an
  unexpected status as a `RequestError` that carries the status and body, so
  the test passes when the operation's promise holds that error with the
  expected request line.
  """
  let _name: String
  let _port: String
  let _expected_line: String
  let _call: {(String, req.Credentials): Promise[(A | req.RequestError)]} val

  new iso create(
    name': String,
    port: String,
    expected_line: String,
    call: {(String, req.Credentials): Promise[(A | req.RequestError)]} val)
  =>
    _name = name'
    _port = port
    _expected_line = expected_line
    _call = call

  fun name(): String =>
    _name

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let base_url = _TestURL(_TestHost(), _port, "")
    let expected_line = _expected_line
    let call = _call

    let responder: _Responder =
      {(request: String): String =>
        let line_end = try request.find("\r\n")? else request.size().isize() end
        let line: String val = request.substring(0, line_end)
        "HTTP/1.1 418 I'm a teapot\r\n" +
          "Content-Length: " + line.size().string() + "\r\n" +
          "\r\n" +
          line
      } val

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, creds, base_url, expected_line, call) =>
          call(base_url, creds).next[None](
            {(result: (A | req.RequestError)) =>
              match \exhaustive\ result
              | let e: req.RequestError =>
                h.assert_eq[U16](
                  418,
                  e.status,
                  "message: " + e.message + ", body: " + e.response_body)
                h.assert_eq[String](expected_line, e.response_body)
                h.complete(e.status == 418)
              | let _: A =>
                h.fail("Operation succeeded against a 418 response")
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)
