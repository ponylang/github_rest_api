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
          commit.get_combined_status().next[None](PrintStatus~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintStatus
  """
  Prints the combined state, context count and first page of statuses.
  """
  fun apply(env: Env, result: CombinedCommitStatusOrError) =>
    match \exhaustive\ result
    | let combined: CombinedCommitStatus =>
      env.out.print(
        combined.state + " across " + combined.total_count.string() +
          " contexts")
      for report in combined.statuses.results.values() do
        env.out.print(
          report.id.string() + " " + report.context + " " + report.state)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
