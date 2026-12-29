use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    try
      let size = MakePerPage(5) as PerPage
      GetIssueBlockers("corekraft", "kore", 9384, creds, size)
        .next[None](PrintIssues~apply(env))
    else
      env.err.print("Invalid page size.")
      env.exitcode(1)
    end

primitive PrintIssues
  """
  Print one blocker URL per line and fetch the next page if available.
  """
  fun apply(env: Env, result: (PaginatedList[Issue] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Issue] =>
      for blocker in page.results.values() do
        env.out.print(blocker.html_url)
      end
      match page.next_page()
      | let p: Promise[(PaginatedList[Issue] | RequestError)] =>
        p.next[None](PrintIssues~apply(env))
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
