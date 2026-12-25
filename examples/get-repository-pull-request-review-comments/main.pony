use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    match \exhaustive\ MakePerPage(5)
    | let size: PerPage =>
      GetRepositoryPullRequestReviewComments(
        "ponylang",
        "ponyc",
        creds
        where sort = SortByUpdated,
        direction = SortDescending,
        per_page = size)
        .next[None](PrintReviewComments~apply(env))
    | let _: ct.ValidationFailure =>
      env.err.print("Invalid page size")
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
