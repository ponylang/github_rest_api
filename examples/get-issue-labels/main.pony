use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetIssueLabels("ponylang", "github_rest_api", 269, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the name and color of each label.
  """
  fun apply(env: Env, result: (PaginatedList[Label] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Label] =>
      for label in page.results.values() do
        env.out.print(label.name + " #" + label.color)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
