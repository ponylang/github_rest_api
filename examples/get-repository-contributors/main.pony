use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryContributors("ponylang", "github_rest_api", creds)
      .next[None](PrintContributors~apply(env))

primitive PrintContributors
  """
  Print the login and commit count for each contributor on this page.
  """
  fun apply(env: Env, result: (PaginatedList[Contributor] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Contributor] =>
      for entry in page.results.values() do
        let login =
          match \exhaustive\ entry.login
          | let account: String => account
          | None => "(no login)"
          end
        env.out.print(login + " " + entry.contributions.string())
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
