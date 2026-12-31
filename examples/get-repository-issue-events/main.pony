use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    try
      let size = MakePerPage(5) as PerPage
      GetRepositoryIssueEvents("ponylang", "github_rest_api", creds, size)
        .next[None](PrintEvents~apply(env))
    else
      env.err.print("Invalid page size.")
      env.exitcode(1)
    end

primitive PrintEvents
  """
  Print one page of events with issue numbers when available.
  """
  fun apply(env: Env, result: (PaginatedList[IssueEvent] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[IssueEvent] =>
      for item in page.results.values() do
        let number =
          match item.issue
          | let issue: Issue => "#" + issue.number.string()
          else "?"
          end
        env.out.print(
          item.created_at + " " + item.user.login + " " + item.event +
          " " + number)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
