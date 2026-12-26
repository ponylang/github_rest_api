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
        env.err.print("Usage: get-check-run-oo CHECK_RUN_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_check_run(id).next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints the check run ID, name, status and conclusion.
  """
  fun apply(env: Env, result: CheckRunOrError) =>
    match \exhaustive\ result
    | let check: CheckRun =>
      let outcome = try check.conclusion as String else "no conclusion" end
      env.out.print(
        check.id.string() + " " + check.name + " " + check.status + " " +
          outcome)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
