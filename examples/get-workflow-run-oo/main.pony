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
        env.err.print("Usage: get-workflow-run-oo RUN_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_workflow_run(id).next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints the run ID, display title, status and conclusion.
  """
  fun apply(env: Env, result: WorkflowRunOrError) =>
    match \exhaustive\ result
    | let run: WorkflowRun =>
      let status = try run.status as String else "unknown" end
      let outcome = try run.conclusion as String else "no conclusion" end
      env.out.print(
        run.id.string() + " " + run.display_title + " " + status + " " +
          outcome)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
