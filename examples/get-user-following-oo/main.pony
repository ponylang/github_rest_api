use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_user("octocat").next[None]({(result: UserOrError) =>
      match \exhaustive\ result
      | let user: User =>
        user.get_following().next[None](PrintUsers~apply(env))
      | let e: RequestError =>
        env.err.print(e.message())
        env.exitcode(1)
      end
    })

primitive PrintUsers
  """
  Prints the login of each account on the page.
  """
  fun apply(env: Env, result: (PaginatedList[User] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[User] =>
      for user in page.results.values() do env.out.print(user.login) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
