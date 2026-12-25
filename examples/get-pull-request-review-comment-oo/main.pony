use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "ponyc")
      .next[None](FetchReviewComment~apply(env))

primitive FetchReviewComment
  """
  Fetches pull request review comment 4364777476 from the repository.
  """
  fun apply(env: Env, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repo: Repository =>
      repo.get_pull_request_review_comment(4364777476)
        .next[None](PrintReviewComment~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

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
