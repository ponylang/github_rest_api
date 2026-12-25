use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError)(env) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_pull_request(274)
            .next[None]({(pr_result: PullRequestOrError)(env) =>
              match \exhaustive\ pr_result
              | let pr: PullRequest =>
                pr.get_commits()
                  .next[None](PrintCommitSummaries~apply(env))
              | let e: RequestError =>
                env.err.print(e.message())
                env.exitcode(1)
              end
            })
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
