use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequestReviewComment("ponylang", "ponyc", 4364777476, creds)
      .next[None](PrintReviewComment~apply(env))

primitive PrintReviewComment
  """
  Prints the review comment's ID, file path, and HTML URL.
  """
  fun apply(env: Env, result: PullRequestReviewCommentOrError) =>
    match \exhaustive\ result
    | let c: PullRequestReviewComment =>
      env.out.print("#" + c.id.string() + " (" + c.path + "): " + c.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
