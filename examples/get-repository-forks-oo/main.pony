use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "ponyc")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_forks().next[None](PrintRepositories~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintRepositories
  """
  Prints the full name of each fork on the page.
  """
  fun apply(env: Env, result: (PaginatedList[Repository] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Repository] =>
      for repo in page.results.values() do env.out.print(repo.full_name) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
