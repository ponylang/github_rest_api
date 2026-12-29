use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    match \exhaustive\ MakePerPage(1)
    | let size: PerPage =>
      GetRepositoryCommits(
        "ponylang",
        "github_rest_api",
        creds
        where sha = "0e66d9f1e8c88edfa375b06452a9dbe52e64af3d",
        per_page = size)
        .next[None]({(result: (PaginatedList[CommitSummary] | RequestError)) =>
          match \exhaustive\ result
          | let page: PaginatedList[CommitSummary] =>
            try
              let summary = page.results(0)?
              summary.get_check_suites().next[None](PrintSuites~apply(env))
            else
              env.err.print("Repository returned no commits")
              env.exitcode(1)
            end
          | let e: RequestError =>
            env.err.print(e.message())
            env.exitcode(1)
          end
        })
    | let _: ct.ValidationFailure =>
      env.err.print("Invalid page size")
      env.exitcode(1)
    end

primitive PrintSuites
  """
  Prints the first page of check suites for the commit.
  """
  fun apply(env: Env, result: (PaginatedList[CheckSuite] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[CheckSuite] =>
      if page.results.size() == 0 then env.out.print("No check suites") end
      for suite in page.results.values() do
        let status = try suite.status as String else "no status" end
        let outcome = try suite.conclusion as String else "no conclusion" end
        env.out.print(
          suite.id.string() + " " + status + " " + outcome + " " +
            suite.latest_check_runs_count.string())
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
