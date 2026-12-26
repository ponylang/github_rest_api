use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryWorkflowArtifacts("ponylang", "ponyc", creds)
      .next[None](PrintResult~apply(env))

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
