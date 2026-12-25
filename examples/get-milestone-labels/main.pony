use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetMilestoneLabels("ponylang", "ponyc", 1, creds)
      .next[None](PrintLabels~apply(env))

primitive PrintLabels
  """
  Prints the name of each label on the page.
  """
  fun apply(env: Env, result: (PaginatedList[Label] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Label] =>
      for lbl in page.results.values() do env.out.print(lbl.name) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
