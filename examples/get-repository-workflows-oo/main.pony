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
          repo.get_workflows().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints the workflow ID, name, path and state.
  """
  fun apply(env: Env, result: (PaginatedList[Workflow] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Workflow] =>
      for wf in page.results.values() do
        env.out.print(
          wf.id.string() + " " + wf.name + " " + wf.path + " " + wf.state)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
