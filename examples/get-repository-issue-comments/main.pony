use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryIssueComments(
      "ponylang",
      "ponyc",
      creds,
      SortByUpdated,
      SortDescending).next[None](PrintResult~apply(env))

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
