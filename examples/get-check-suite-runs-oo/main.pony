use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let id =
      try
        if env.args.size() != 2 then error end
        let n = env.args(1)?.i64()?
        if (n <= 0) or (n.string() != env.args(1)?) then error end
        n
      else
        env.err.print("Usage: get-check-suite-runs-oo CHECK_SUITE_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_check_suite_runs(id).next[None](PrintChecks~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintChecks
  """
  Prints the first page of check runs in the suite.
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
