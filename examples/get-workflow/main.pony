use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetWorkflow("ponylang", "github_rest_api", "pr.yml", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the workflow ID, name, path and state.
  """
  fun apply(env: Env, result: WorkflowOrError) =>
    match \exhaustive\ result
    | let wf: Workflow =>
      env.out.print(
        wf.id.string() + " " + wf.name + " " + wf.path + " " + wf.state)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
