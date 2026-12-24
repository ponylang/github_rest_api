use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryPullRequests(
      "ponylang",
      "ponyc",
      creds where base = "main", sort = SortByUpdated)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the web address of each pull request on the first page.
  """
  fun apply(env: Env, result: (PaginatedList[PullRequest] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[PullRequest] =>
      for pr in page.results.values() do
        env.out.print(pr.html_url)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
