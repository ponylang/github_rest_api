use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetCommit(
      "ponylang",
      "github_rest_api",
      "082cab11bd0d0b2de4887c28cf9aec48979f3204",
      creds)
      .next[None]({(result: CommitOrError) =>
        match \exhaustive\ result
        | let commit: Commit =>
          commit.get_pull_requests()
            .next[None](PrintCommitPullRequests~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintCommitPullRequests
  """
  Prints each pull request and its merge timestamp if available.
  """
  fun apply(env: Env, result: (PaginatedList[PullRequest] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[PullRequest] =>
      for pr in page.results.values() do
        env.out.print("#" + pr.number.string() + ": " + pr.title)
        match pr.merged_at
        | let timestamp: String => env.out.print("  Merged at " + timestamp)
        end
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
