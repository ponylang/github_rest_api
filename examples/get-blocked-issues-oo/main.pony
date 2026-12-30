use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    try
      let size = MakePerPage(1) as PerPage
      GetIssue("corekraft", "kore", 9380, creds)
        .next[None]({(result: IssueOrError) =>
          match \exhaustive\ result
          | let issue: Issue =>
            issue.get_blocked_issues(size).next[None](PrintIssues~apply(env))
          | let e: RequestError =>
            env.err.print(e.message())
            env.exitcode(1)
          end
        })
    else
      env.err.print("Invalid page size.")
      env.exitcode(1)
    end

primitive PrintIssues
  """
  Print one blocked issue URL per line and fetch the next page if available.
  """
  fun apply(env: Env, result: (PaginatedList[Issue] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Issue] =>
      for blocked in page.results.values() do
        env.out.print(blocked.html_url)
      end
      match page.next_page()
      | let p: Promise[(PaginatedList[Issue] | RequestError)] =>
        p.next[None](PrintIssues~apply(env))
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
