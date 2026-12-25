use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetIssue("ponylang", "github_rest_api", 269, creds)
      .next[None]({(result: IssueOrError) =>
        match \exhaustive\ result
        | let issue: Issue =>
          issue.get_labels().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
