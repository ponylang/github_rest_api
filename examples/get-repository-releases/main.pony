use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryReleases("ponylang", "github_rest_api", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the tag and web address of each release.
  """
  fun apply(env: Env, result: (PaginatedList[Release] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Release] =>
      for release in page.results.values() do
        env.out.print(release.tag_name + " " + release.html_url)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
