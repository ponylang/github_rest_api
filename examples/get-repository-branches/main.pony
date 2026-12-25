use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryBranches("ponylang", "github_rest_api", creds)
      .next[None](PrintBranches~apply(env))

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
