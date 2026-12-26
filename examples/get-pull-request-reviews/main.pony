use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequestReviews("ponylang", "ponyc", 5787, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the ID, reviewer and state for each review on this page.
  """
  fun apply(
    env: Env,
    result: (PaginatedList[PullRequestReview] | RequestError))
  =>
    match \exhaustive\ result
    | let r: PaginatedList[PullRequestReview] =>
      for review in r.results.values() do
        env.out.print(
          review.id.string() + " " + review.user.login + " " + review.state)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
