use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetUserStarredRepositories("octocat", creds)
      .next[None](PrintRepositories~apply(env))

primitive PrintRepositories
  """
  Prints the full name of each repository on the page.
  """
  fun apply(env: Env, result: (PaginatedList[Repository] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Repository] =>
      for repo in page.results.values() do env.out.print(repo.full_name) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
