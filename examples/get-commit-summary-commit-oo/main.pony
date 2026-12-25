use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequestCommits("ponylang", "github_rest_api", 274, creds)
      .next[None]({(result: (PaginatedList[CommitSummary] | RequestError)) =>
        match \exhaustive\ result
        | let page: PaginatedList[CommitSummary] =>
          try
            let summary = page.results(0)?
            summary.get_commit().next[None](PrintCommit~apply(env))
          else
            env.err.print("Pull request has no commits")
            env.exitcode(1)
          end
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintCommit
  """
  Prints the commit SHA and the count of changed files on the first page.
  """
  fun apply(env: Env, result: CommitOrError) =>
    match \exhaustive\ result
    | let commit: Commit =>
      env.out.print(
        commit.sha + ": " + commit.files.results.size().string() + " files")
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
