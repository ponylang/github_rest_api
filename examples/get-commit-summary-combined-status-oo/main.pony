use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    match \exhaustive\ MakePerPage(1)
    | let size: PerPage =>
      GetRepositoryCommits(
        "kubernetes",
        "kubernetes",
        creds
        where sha = "3999e0b04ad58eb9f0e85be5530595f3e746bac3",
        per_page = size)
        .next[None]({(result: (PaginatedList[CommitSummary] | RequestError)) =>
          match \exhaustive\ result
          | let page: PaginatedList[CommitSummary] =>
            try
              let summary = page.results(0)?
              summary.get_combined_status().next[None](PrintStatus~apply(env))
            else
              env.err.print("Repository returned no commits")
              env.exitcode(1)
            end
          | let e: RequestError =>
            env.err.print(e.message())
            env.exitcode(1)
          end
        })
    | let _: ct.ValidationFailure =>
      env.err.print("Invalid page size")
      env.exitcode(1)
    end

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
