use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequest("ponylang", "ponyc", 3278, creds)
      .next[None]({(result: PullRequestOrError) =>
        match \exhaustive\ result
        | let pr: PullRequest =>
          pr.get_comments().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints the web address of each comment on the first page.
  """
  fun apply(env: Env, result: (PaginatedList[IssueComment] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[IssueComment] =>
      for comment in page.results.values() do
        env.out.print(comment.html_url)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
