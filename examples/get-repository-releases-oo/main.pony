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
          repo.get_releases().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
