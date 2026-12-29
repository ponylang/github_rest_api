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
        env.err.print("Usage: get-check-suite-oo CHECK_SUITE_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_check_suite(id).next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Print the suite ID, status, conclusion and latest run count.
  """
  fun apply(env: Env, result: CheckSuiteOrError) =>
    match \exhaustive\ result
    | let suite: CheckSuite =>
      let status = try suite.status as String else "no status" end
      let outcome = try suite.conclusion as String else "no conclusion" end
      env.out.print(
        suite.id.string() + " " + status + " " + outcome + " " +
          suite.latest_check_runs_count.string())
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
