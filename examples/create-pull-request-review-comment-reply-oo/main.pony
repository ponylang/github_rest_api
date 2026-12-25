use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 5 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let comment_id = env.args(3)?.i64()?
      let body = env.args(4)?
      if (owner == "") or (repo == "") or (comment_id <= 0) or (body == "")
      then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None](FetchReviewComment~apply(env, comment_id, body))
          | let failure: ct.ValidationFailure =>
            for msg in failure.errors().values() do env.err.print(msg) end
            env.exitcode(1)
          end
          return
        end
      end
      env.err.print("Set GITHUB_TOKEN to a personal access token.")
      env.exitcode(1)
    else
      env.err.print(
        "Usage: create-pull-request-review-comment-reply-oo " +
          "OWNER REPO COMMENT_ID BODY")
      env.exitcode(1)
    end

primitive FetchReviewComment
  """
  Fetches the review comment from the repository.
  """
  fun apply(
    env: Env,
    comment_id: I64,
    body: String,
    result: RepositoryOrError)
  =>
    match \exhaustive\ result
    | let repository: Repository =>
      repository.get_pull_request_review_comment(comment_id)
        .next[None](PostReply~apply(env, body))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PostReply
  """
  Posts the reply on the fetched review comment.
  """
  fun apply(env: Env, body: String, result: PullRequestReviewCommentOrError) =>
    match \exhaustive\ result
    | let comment: PullRequestReviewComment =>
      comment.reply(body).next[None](PrintReviewComment~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintReviewComment
  """
  Prints the created reply's ID and HTML URL.
  """
  fun apply(env: Env, result: PullRequestReviewCommentOrError) =>
    match \exhaustive\ result
    | let c: PullRequestReviewComment =>
      env.out.print("Created reply #" + c.id.string() + ": " + c.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
