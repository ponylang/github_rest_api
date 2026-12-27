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
        env.err.print("Usage: get-workflow-artifact-oo ARTIFACT_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "ponyc")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_workflow_artifact(id).next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints artifact and run IDs, size in bytes, expiration and name.
  """
  fun apply(env: Env, result: WorkflowArtifactOrError) =>
    match \exhaustive\ result
    | let a: WorkflowArtifact =>
      let run_id = try (a.workflow_run_id as I64).string() else "-" end
      env.out.print(
        a.id.string() + " " + run_id + " " + a.size_in_bytes.string() +
          " " + a.expires_at + " " + a.name)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
