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
        env.err.print("Usage: get-workflow-run-artifacts-oo RUN_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GetWorkflowRun("ponylang", "ponyc", id, creds)
      .next[None]({(result: WorkflowRunOrError) =>
        match \exhaustive\ result
        | let run: WorkflowRun =>
          run.get_artifacts().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints artifact and run IDs, size in bytes, expiration and name.
  """
  fun apply(
    env: Env,
    result: (PaginatedList[WorkflowArtifact] | RequestError))
  =>
    match \exhaustive\ result
    | let page: PaginatedList[WorkflowArtifact] =>
      for a in page.results.values() do
        let run_id = try (a.workflow_run_id as I64).string() else "-" end
        env.out.print(
          a.id.string() + " " + run_id + " " + a.size_in_bytes.string() +
            " " + a.expires_at + " " + a.name)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
