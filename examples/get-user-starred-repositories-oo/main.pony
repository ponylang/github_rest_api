use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_user("octocat")
      .next[None](ListStarred~apply(env))

primitive ListStarred
  """
  Lists repositories starred by the fetched user.
  """
  fun apply(env: Env, result: UserOrError) =>
    match \exhaustive\ result
    | let user: User =>
      user.get_starred_repos().next[None](PrintRepositories~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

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
