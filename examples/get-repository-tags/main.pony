use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryTags("ponylang", "github_rest_api", creds)
      .next[None](PrintTags~apply(env))

primitive PrintTags
  """
  Prints the name and target commit SHA of each tag on the page.
  """
  fun apply(env: Env, result: (PaginatedList[Tag] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Tag] =>
      for tag' in page.results.values() do
        env.out.print(tag'.name + ": " + tag'.commit_sha)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
