use ct = "constrained_types"
use "net"
use "pony_test"
use req = "request"

primitive \nodoc\ _IntegrationCredentials
  """
  Credentials for the integration tests: authenticated with `GITHUB_TOKEN`
  when it is set to a valid token, so the tests don't use up the
  unauthenticated rate limit, and unauthenticated otherwise. A `GITHUB_TOKEN`
  that is not a valid token fails the test.
  """
  fun apply(h: TestHelper): req.Credentials =>
    let auth = TCPConnectAuth(h.env.root)
    for v in h.env.vars.values() do
      if v.at("GITHUB_TOKEN=", 0) then
        let token: String val = v.substring(13)
        match \exhaustive\ req.MakeGitHubToken(token)
        | let t: req.GitHubToken => return req.Credentials(auth, t)
        | let _: ct.ValidationFailure =>
          h.fail("GITHUB_TOKEN is set but is not a valid GitHub token")
        end
      end
    end
    req.Credentials(auth)

class \nodoc\ _TestIntegrationGetRepository is UnitTest
  """
  `GetRepository` converts a live api.github.com repository response.
  """
  fun name(): String => "integration/smoke/get-repository"

  fun ref apply(h: TestHelper) =>
    h.long_test(30_000_000_000)
    GetRepository("ponylang", "ponyc", _IntegrationCredentials(h))
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          h.assert_eq[String]("ponylang/ponyc", repo.full_name)
          h.complete(true)
        | let e: req.RequestError =>
          h.fail("GetRepository failed: " + e.message())
          h.complete(false)
        end
      })

class \nodoc\ _TestIntegrationGetRepositoryIssues is UnitTest
  """
  `GetRepositoryIssues` converts a live page of issues.
  """
  fun name(): String => "integration/smoke/get-repository-issues"

  fun ref apply(h: TestHelper) =>
    h.long_test(30_000_000_000)
    let per_page =
      match \exhaustive\ MakePerPage(5)
      | let p: PerPage => p
      | let _: ct.ValidationFailure =>
        h.fail("MakePerPage(5) should succeed")
        return
      end
    GetRepositoryIssues(
      "ponylang",
      "ponyc",
      _IntegrationCredentials(h)
      where state = StateAll, per_page = per_page)
      .next[None](
        {(result: (PaginatedList[Issue] | req.RequestError)) =>
          match \exhaustive\ result
          | let page: PaginatedList[Issue] =>
            h.assert_eq[USize](5, page.results.size())
            h.complete(true)
          | let e: req.RequestError =>
            h.fail("GetRepositoryIssues failed: " + e.message())
            h.complete(false)
          end
        })

class \nodoc\ _TestIntegrationGetPullRequest is UnitTest
  """
  `GetPullRequest` converts a live, merged pull request.
  """
  fun name(): String => "integration/smoke/get-pull-request"

  fun ref apply(h: TestHelper) =>
    h.long_test(30_000_000_000)
    let creds = _IntegrationCredentials(h)
    GetPullRequest("ponylang", "github_rest_api", 241, creds)
      .next[None]({(result: PullRequestOrError) =>
        match \exhaustive\ result
        | let pr: PullRequest =>
          h.assert_eq[I64](241, pr.number)
          h.complete(true)
        | let e: req.RequestError =>
          h.fail("GetPullRequest failed: " + e.message())
          h.complete(false)
        end
      })

class \nodoc\ _TestIntegrationGetPublicGists is UnitTest
  """
  `GetPublicGists` converts a live page of public gists. The gists change
  all the time, so this test checks the conversion of whatever GitHub
  returns.
  """
  fun name(): String => "integration/smoke/get-public-gists"

  fun ref apply(h: TestHelper) =>
    h.long_test(30_000_000_000)
    GetPublicGists(_IntegrationCredentials(h))
      .next[None](
        {(result: (PaginatedList[Gist] | req.RequestError)) =>
          match \exhaustive\ result
          | let page: PaginatedList[Gist] =>
            h.assert_true(page.results.size() > 0, "no public gists")
            h.complete(true)
          | let e: req.RequestError =>
            h.fail("GetPublicGists failed: " + e.message())
            h.complete(false)
          end
        })
