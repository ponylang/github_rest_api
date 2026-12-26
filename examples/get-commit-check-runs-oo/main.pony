use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetCommit(
      "ponylang",
      "github_rest_api",
      "f2e305eb08442b1b2ac4a7d608c3a922badffdeb",
      creds)
      .next[None]({(result: CommitOrError) =>
        match \exhaustive\ result
        | let commit: Commit =>
          commit.get_check_runs().next[None](PrintChecks~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
