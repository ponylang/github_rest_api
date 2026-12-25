use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    match \exhaustive\ MakePerPage(5)
    | let size: PerPage =>
      GitHub(creds).get_repo("ponylang", "github_rest_api")
        .next[None]({(result: RepositoryOrError) =>
          match \exhaustive\ result
          | let repo: Repository =>
            repo.get_commits(where sha = "main", per_page = size)
              .next[None](PrintCommitSummaries~apply(env))
          | let e: RequestError =>
            env.err.print(e.message())
            env.exitcode(1)
          end
        })
    | let _: ct.ValidationFailure =>
      env.err.print("Invalid page size")
      env.exitcode(1)
    end

primitive PrintCommitSummaries
  """
  Prints the SHA and author name of each commit summary on the page.
  """
  fun apply(
    env: Env,
    result: (PaginatedList[CommitSummary] | RequestError))
  =>
    match \exhaustive\ result
    | let page: PaginatedList[CommitSummary] =>
      for commit in page.results.values() do
        env.out.print(commit.sha + " (" + commit.git_commit.author.name + ")")
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
