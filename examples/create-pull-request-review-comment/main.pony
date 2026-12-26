use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 8 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      let commit_id = env.args(4)?
      let path = env.args(5)?
      let line = env.args(6)?.i64()?
      let body = env.args(7)?
      if (owner == "") or (repo == "") or (number <= 0) or
        (commit_id == "") or (path == "") or (line <= 0) or (body == "")
      then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            CreatePullRequestReviewComment(
              owner,
              repo,
              number,
              body,
              commit_id,
              path,
              LineComment(line),
              creds)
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
        "Usage: create-pull-request-review-comment " +
          "OWNER REPO PULL_NUMBER COMMIT_ID PATH LINE BODY")
      env.exitcode(1)
    end

primitive PrintReviewComment
  """
  Prints the created review comment's ID and HTML URL.
  """
  fun apply(env: Env, result: PullRequestReviewCommentOrError) =>
    match \exhaustive\ result
    | let c: PullRequestReviewComment =>
      env.out.print("Created #" + c.id.string() + ": " + c.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
