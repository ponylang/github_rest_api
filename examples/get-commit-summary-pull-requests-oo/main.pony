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
        "ponylang",
        "github_rest_api",
        creds
        where sha = "082cab11bd0d0b2de4887c28cf9aec48979f3204",
        per_page = size)
        .next[None]({(result: (PaginatedList[CommitSummary] | RequestError)) =>
          match \exhaustive\ result
          | let page: PaginatedList[CommitSummary] =>
            try
              let summary = page.results(0)?
              summary.get_pull_requests()
                .next[None](PrintPullRequests~apply(env))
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

primitive PrintPullRequests
  """
  Prints the number and title of each pull request on the page.
  """
  fun apply(env: Env, result: (PaginatedList[PullRequest] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[PullRequest] =>
      for pr in page.results.values() do
        env.out.print("#" + pr.number.string() + ": " + pr.title)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
