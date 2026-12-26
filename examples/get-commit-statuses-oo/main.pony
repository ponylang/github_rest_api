use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetCommit(
      "kubernetes",
      "kubernetes",
      "3999e0b04ad58eb9f0e85be5530595f3e746bac3",
      creds)
      .next[None]({(result: CommitOrError) =>
        match \exhaustive\ result
        | let commit: Commit =>
          commit.get_statuses().next[None](PrintStatus~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintStatus
  """
  Prints the first page of status reports, newest first.
  """
  fun apply(env: Env, result: (PaginatedList[CommitStatus] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[CommitStatus] =>
      if page.results.size() == 0 then env.out.print("No statuses") end
      for report in page.results.values() do
        env.out.print(
          report.id.string() + " " + report.context + " " + report.state)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
