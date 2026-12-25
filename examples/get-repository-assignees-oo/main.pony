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
          repo.get_assignees().next[None](PrintUsers~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
