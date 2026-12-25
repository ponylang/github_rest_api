use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CommitListTestFixture
  fun repo(base_url: String, creds: req.Credentials): Repository ? =>
    let json =
      _TestRepositoryJSON("x")
        .update("commits_url", base_url + "/mock/commits{/sha}")
    RepositoryJSONConverter(JSONNav(json), creds)?

  fun pr(base_url: String, creds: req.Credentials): PullRequest ? =>
    let json =
      _TestPullRequestJSON("x")
        .update("url", base_url + "/mock/pulls/42")
    PullRequestJSONConverter(JSONNav(json), creds)?

  fun summary(
    base_url: String,
    creds: req.Credentials,
    sha: String = "abc123")
    : CommitSummary ?
  =>
    let json =
      _TestCommitSummaryJSON("x")
        .update("sha", sha)
        .update("url", base_url + "/mock/commits/" + sha)
    CommitSummaryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _CommitListTests
  fun tests(test: PonyTest) =>
    let format_summary =
      {(cs: CommitSummary): String =>
        cs.sha + ":" + cs.git_commit.author.name + ":" +
          cs.git_commit.message + ":" + cs.url
      } val
    let page1_commits: String =
      JSONArray.push(_TestCommitSummaryJSON("first")).print()
    let page2_commits: String =
      JSONArray.push(_TestCommitSummaryJSON("second")).print()
    let expected1 = "cssha_first:name_first:message_first:csurl_first"
    let expected2 = "cssha_second:name_second:message_second:csurl_second"

    test(_TestFollowsNextPage[CommitSummary](
      "commit-lists/repo-commits-follows-next-page",
      "48571",
      page1_commits,
      page2_commits,
      expected1,
      expected2,
      format_summary,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        GetRepositoryCommits._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestFollowsNextPage[CommitSummary](
      "commit-lists/repo-commits-oo-follows-next-page",
      "48572",
      page1_commits,
      page2_commits,
      expected1,
      expected2,
      format_summary,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        try
          _CommitListTestFixture.repo(base_url, creds)?.get_commits()
        else
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestFollowsNextPage[CommitSummary](
      "commit-lists/pr-commits-follows-next-page",
      "48573",
      page1_commits,
      page2_commits,
      expected1,
      expected2,
      format_summary,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        GetPullRequestCommits._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestFollowsNextPage[CommitSummary](
      "commit-lists/pr-commits-oo-follows-next-page",
      "48574",
      page1_commits,
      page2_commits,
      expected1,
      expected2,
      format_summary,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        try
          _CommitListTestFixture.pr(base_url, creds)?.get_commits()
        else
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestCommitSummaryGetCommitAndError)
    test(_TestFollowsNextPage[PullRequest](
      "commit-lists/summary-get-pull-requests-follows-next-page",
      "48576",
      JSONArray.push(_TestPullRequestJSON("first")).print(),
      JSONArray.push(_TestPullRequestJSON("second")).print(),
      "ptitle_first",
      "ptitle_second",
      {(pr: PullRequest): String => pr.title } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          _CommitListTestFixture.summary(base_url, creds)?.get_pull_requests()
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestCommitListQueryParams)
    test(_TestCommitListURLValidBoundaries)
    test(_TestGetRepositoryCommitsInvalidPathSegments)
    test(_TestGetPullRequestCommitsInvalidPathSegments)
    test(_TestInvalidWriteTemplate[PaginatedList[CommitSummary]](
      "commit-lists/invalid-template/get-repository-commits",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        GetRepositoryCommits._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[CommitSummary]](
      "commit-lists/invalid-template/get-pull-request-commits",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        GetPullRequestCommits._apply_at(
          "https://invalid{", "o", "r", 42, creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[CommitSummary]](
      "commit-lists/invalid-template/repo-get-commits",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        try
          _CommitListTestFixture.repo("https://invalid{", creds)?.get_commits()
        else
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ _TestCommitSummaryGetCommitAndError is UnitTest
  fun name(): String => "commit-lists/summary-get-commit-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48575"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_commit")?, sslctx)
    let commit_body: String =
      _TestCommitJSON("full").update("sha", "abc123").print()
    let responder: _Responder =
      {(request: String)(commit_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_commit\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /mock/commits/abc123 HTTP/1.1\r\n") then
          "HTTP/1.1 200 OK\r\nContent-Length: " + commit_body.size().string() +
            "\r\n\r\n" + commit_body
        elseif request.at("GET /mock/commits/missing HTTP/1.1\r\n") then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    let ok_summary = _CommitListTestFixture.summary(base_url, creds, "abc123")?
    let missing_summary =
      _CommitListTestFixture.summary(base_url, creds, "missing")?
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, ok_summary, missing_summary) =>
          ok_summary.get_commit().next[None]({(result: CommitOrError) =>
            match \exhaustive\ result
            | let commit: Commit =>
              h.assert_eq[String]("abc123", commit.sha)
              h.assert_eq[USize](1, commit.files.results.size())
              missing_summary.get_commit()
                .next[None]({(err_result: CommitOrError) =>
                  match \exhaustive\ err_result
                  | let _: Commit =>
                    h.fail("Expected UnexpectedStatus 404, got Commit")
                    h.complete(false)
                  | let s: req.UnexpectedStatus =>
                    h.assert_eq[U16](404, s.status())
                    h.complete(true)
                  | let e: req.RequestError =>
                    h.fail("Expected UnexpectedStatus 404, got " + e.message())
                    h.complete(false)
                  end
                })
            | let e: req.RequestError =>
              h.fail("Expected Commit, got " + e.message())
              h.complete(false)
            end
          })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCommitListQueryParams is UnitTest
  fun name(): String => "commit-lists/query-params"

  fun ref apply(h: TestHelper) ? =>
    let size = MakePerPage(7) as PerPage
    h.assert_eq[String]("", _CommitListQueryParams())
    h.assert_eq[String]("?sha=main", _CommitListQueryParams(where sha = "main"))
    h.assert_eq[String](
      "?path=src%2Fa%20b.pony",
      _CommitListQueryParams(where path = "src/a b.pony"))
    h.assert_eq[String](
      "?author=a%2Bb%40ex.com",
      _CommitListQueryParams(where author = "a+b@ex.com"))
    h.assert_eq[String](
      "?committer=c%2Fd",
      _CommitListQueryParams(where committer = "c/d"))
    h.assert_eq[String](
      "?since=2026-01-01T00%3A00%3A00Z",
      _CommitListQueryParams(where since = "2026-01-01T00:00:00Z"))
    h.assert_eq[String](
      "?until=2026-02-01T00%3A00%3A00Z",
      _CommitListQueryParams(where until' = "2026-02-01T00:00:00Z"))
    h.assert_eq[String](
      "?per_page=7",
      _CommitListQueryParams(where per_page = size))
    h.assert_eq[String](
      "?sha=s&path=p&author=a&committer=c&since=t1&until=t2&per_page=7",
      _CommitListQueryParams("s", "p", "a", "c", "t1", "t2", size))

class \nodoc\ _TestCommitListURLValidBoundaries is UnitTest
  fun name(): String => "commit-lists/url-valid-boundaries"

  fun ref apply(h: TestHelper) =>
    let base = "https://api.github.com"
    let cases: Array[(String, String, String, String)] val =
      [ (".hidden", "repo.git", ".hidden", "repo.git")
        ("a..b", "foo.", "a..b", "foo.")
        ("...", "bar..baz", "...", "bar..baz") ]
    for (owner, repo, exp_owner, exp_repo) in cases.values() do
      let expected_repo: String =
        base + "/repos/" + exp_owner + "/" + exp_repo + "/commits"
      match \exhaustive\ _CommitListURL.repo_url(base, owner, repo)
      | let u: String => h.assert_eq[String](expected_repo, u)
      | let e: req.InvalidURL =>
        h.fail("Expected valid repo URL, got " + e.message())
      end
      let expected_pr: String =
        base + "/repos/" + exp_owner + "/" + exp_repo + "/pulls/42/commits"
      match \exhaustive\ _CommitListURL.pull_request_url(base, owner, repo, 42)
      | let u: String => h.assert_eq[String](expected_pr, u)
      | let e: req.InvalidURL =>
        h.fail("Expected valid PR URL, got " + e.message())
      end
    end

class \nodoc\ _TestGetRepositoryCommitsInvalidPathSegments is UnitTest
  fun name(): String => "commit-lists/get-repository-commits-invalid-segments"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    let owner_err = "Owner cannot be empty, \".\", or \"..\""
    let repo_err = "Repository cannot be empty, \".\", or \"..\""
    let cases: Array[(String, String, String)] val =
      [ ("", "repo", owner_err)
        (".", "repo", owner_err)
        ("..", "repo", owner_err)
        ("owner", "", repo_err)
        ("owner", ".", repo_err)
        ("owner", "..", repo_err) ]
    h.long_test(10_000_000_000)
    let promises =
      Array[Promise[(PaginatedList[CommitSummary] | req.RequestError)]]
    for (owner, repo, expected) in cases.values() do
      promises.push(
        GetRepositoryCommits._apply_at(
          "https://example.invalid", owner, repo, creds)
          .next[(PaginatedList[CommitSummary] | req.RequestError)](
            {(result: (PaginatedList[CommitSummary] | req.RequestError))
              : (PaginatedList[CommitSummary] | req.RequestError)
            =>
              match \exhaustive\ result
              | let e: req.InvalidURL =>
                h.assert_eq[String](expected, e.message())
              | let e: req.RequestError =>
                h.fail("Expected InvalidURL, got " + e.message())
              | let _: PaginatedList[CommitSummary] =>
                h.fail("Expected InvalidURL, got PaginatedList")
              end
              result
            }))
    end
    Promises[(PaginatedList[CommitSummary] | req.RequestError)]
      .join(promises.values())
      .next[None]({(results: Array[(PaginatedList[CommitSummary]
        | req.RequestError)] val)
      =>
        h.complete(true)
      })

class \nodoc\ _TestGetPullRequestCommitsInvalidPathSegments is UnitTest
  fun name(): String => "commit-lists/get-pull-request-commits-invalid-segments"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    let owner_err = "Owner cannot be empty, \".\", or \"..\""
    let repo_err = "Repository cannot be empty, \".\", or \"..\""
    let cases: Array[(String, String, String)] val =
      [ ("", "repo", owner_err)
        (".", "repo", owner_err)
        ("..", "repo", owner_err)
        ("owner", "", repo_err)
        ("owner", ".", repo_err)
        ("owner", "..", repo_err) ]
    h.long_test(10_000_000_000)
    let promises =
      Array[Promise[(PaginatedList[CommitSummary] | req.RequestError)]]
    for (owner, repo, expected) in cases.values() do
      promises.push(
        GetPullRequestCommits._apply_at(
          "https://example.invalid", owner, repo, 42, creds)
          .next[(PaginatedList[CommitSummary] | req.RequestError)](
            {(result: (PaginatedList[CommitSummary] | req.RequestError))
              : (PaginatedList[CommitSummary] | req.RequestError)
            =>
              match \exhaustive\ result
              | let e: req.InvalidURL =>
                h.assert_eq[String](expected, e.message())
              | let e: req.RequestError =>
                h.fail("Expected InvalidURL, got " + e.message())
              | let _: PaginatedList[CommitSummary] =>
                h.fail("Expected InvalidURL, got PaginatedList")
              end
              result
            }))
    end
    Promises[(PaginatedList[CommitSummary] | req.RequestError)]
      .join(promises.values())
      .next[None]({(results: Array[(PaginatedList[CommitSummary]
        | req.RequestError)] val)
      =>
        h.complete(true)
      })
