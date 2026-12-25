use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryAssignees("ponylang", "github_rest_api", creds)
      .next[None](PrintUsers~apply(env))

primitive PrintUsers
  """
  Prints the login of each assignee on the page.
  """
  fun apply(env: Env, result: (PaginatedList[User] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[User] =>
      for user in page.results.values() do env.out.print(user.login) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
