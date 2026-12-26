use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryWorkflowRuns("ponylang", "github_rest_api", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the run ID, display title, status and conclusion.
  """
  fun apply(env: Env, result: (PaginatedList[WorkflowRun] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[WorkflowRun] =>
      for run in page.results.values() do
        let status = try run.status as String else "unknown" end
        let outcome = try run.conclusion as String else "no conclusion" end
        env.out.print(
          run.id.string() + " " + run.display_title + " " + status + " " +
            outcome)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
