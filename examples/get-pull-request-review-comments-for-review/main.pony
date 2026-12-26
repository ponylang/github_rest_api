use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequestReviewCommentsForReview(
      "ponylang", "ponyc", 5787, 5612643745, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the comment IDs and paths on this page.
  """
  fun apply(
    env: Env,
    result: (PaginatedList[PullRequestReviewComment] | RequestError))
  =>
    match \exhaustive\ result
    | let r: PaginatedList[PullRequestReviewComment] =>
      for comment in r.results.values() do
        env.out.print(comment.id.string() + " " + comment.path)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
