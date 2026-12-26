use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequestReview("ponylang", "ponyc", 5787, 5612643745, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the reviewer and state.
  """
  fun apply(env: Env, result: PullRequestReviewOrError) =>
    match \exhaustive\ result
    | let r: PullRequestReview =>
      env.out.print(r.user.login + " " + r.state)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
