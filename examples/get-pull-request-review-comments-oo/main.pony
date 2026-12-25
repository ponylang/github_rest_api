use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    match \exhaustive\ MakePerPage(5)
    | let size: PerPage =>
      GitHub(creds).get_repo("ponylang", "ponyc")
        .next[None](FetchPullRequest~apply(env, size))
    | let _: ct.ValidationFailure =>
      env.err.print("Invalid page size")
      env.exitcode(1)
    end

primitive FetchPullRequest
  """
  Fetches pull request #5787 from the repository.
  """
  fun apply(env: Env, size: PerPage, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repo: Repository =>
      repo.get_pull_request(5787)
        .next[None](FetchReviewComments~apply(env, size))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive FetchReviewComments
  """
  Lists inline review comments on the fetched pull request.
  """
  fun apply(env: Env, size: PerPage, result: PullRequestOrError) =>
    match \exhaustive\ result
    | let pr: PullRequest =>
      pr.get_review_comments(where per_page = size)
        .next[None](PrintReviewComments~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintReviewComments
  """
  Prints the ID and file path of each pull request review comment on the page.
  """
  fun apply(
    env: Env,
    result: (PaginatedList[PullRequestReviewComment] | RequestError))
  =>
    match \exhaustive\ result
    | let page: PaginatedList[PullRequestReviewComment] =>
      for c in page.results.values() do
        env.out.print("#" + c.id.string() + " (" + c.path + ")")
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
