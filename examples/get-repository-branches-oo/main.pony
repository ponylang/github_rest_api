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
          repo.get_branches().next[None](PrintBranches~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintBranches
  """
  Prints the name and tip commit SHA of each branch on the page.
  """
  fun apply(env: Env, result: (PaginatedList[Branch] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Branch] =>
      for branch in page.results.values() do
        env.out.print(branch.name + ": " + branch.commit_sha)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
