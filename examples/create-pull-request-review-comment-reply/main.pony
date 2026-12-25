use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 6 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      let comment_id = env.args(4)?.i64()?
      let body = env.args(5)?
      if (owner == "") or (repo == "") or (number <= 0) or
        (comment_id <= 0) or (body == "")
      then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            CreatePullRequestReviewCommentReply(
              owner, repo, number, comment_id, body, creds)
              .next[None](PrintReviewComment~apply(env))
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
        "Usage: create-pull-request-review-comment-reply " +
          "OWNER REPO PULL_NUMBER COMMENT_ID BODY")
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
