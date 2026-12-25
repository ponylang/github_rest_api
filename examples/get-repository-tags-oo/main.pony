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
          repo.get_tags().next[None](PrintTags~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
