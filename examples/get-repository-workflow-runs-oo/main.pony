use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_workflow_runs().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
