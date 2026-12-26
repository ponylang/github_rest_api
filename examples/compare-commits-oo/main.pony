use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.compare_commits(where base = "cc7b172", head = "239a472")
            .next[None](PrintComparison~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
