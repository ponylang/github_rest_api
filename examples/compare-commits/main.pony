use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    CompareCommits(
      "ponylang",
      "github_rest_api"
      where base = "cc7b172",
      head = "239a472",
      creds = creds)
      .next[None](PrintComparison~apply(env))

primitive PrintComparison
  """
  Prints the comparison status, changed file count and first page of commits.
  """
  fun apply(env: Env, result: CommitComparisonOrError) =>
    match \exhaustive\ result
    | let c: CommitComparison =>
      env.out.print(c.status + ", files listed: " + c.files.size().string())
      for commit in c.commits.results.values() do
        env.out.print(commit.sha)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
