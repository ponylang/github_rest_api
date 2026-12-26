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
        where sha = "f2e305eb08442b1b2ac4a7d608c3a922badffdeb",
        per_page = size)
        .next[None]({(result: (PaginatedList[CommitSummary] | RequestError)) =>
          match \exhaustive\ result
          | let page: PaginatedList[CommitSummary] =>
            try
              let summary = page.results(0)?
              summary.get_check_runs().next[None](PrintChecks~apply(env))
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

primitive PrintChecks
  """
  Prints the first page of check runs for the commit.
  """
  fun apply(env: Env, result: (PaginatedList[CheckRun] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[CheckRun] =>
      if page.results.size() == 0 then env.out.print("No check runs") end
      for check in page.results.values() do
        let outcome = try check.conclusion as String else "no conclusion" end
        env.out.print(
          check.id.string() + " " + check.name + " " + check.status + " " +
            outcome)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
