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
      let commit_id = env.args(4)?
      let body = env.args(5)?
      if (owner == "") or (repo == "") or (number <= 0) or
        (commit_id == "") or (body == "")
      then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            let action = CommentOnReview(body)
            GetPullRequest(owner, repo, number, creds)
              .next[None]({(result: PullRequestOrError) =>
                match \exhaustive\ result
                | let pr: PullRequest =>
                  pr.create_review(action, commit_id)
                    .next[None](PrintResult~apply(env))
                | let e: RequestError =>
                  env.err.print(e.message())
                  env.exitcode(1)
                end
              })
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
        "Usage: create-pull-request-review-oo " +
          "OWNER REPO PULL_NUMBER COMMIT_ID BODY")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the submitted review's ID and URL.
  """
  fun apply(env: Env, result: PullRequestReviewOrError) =>
    match \exhaustive\ result
    | let r: PullRequestReview =>
      env.out.print("Submitted #" + r.id.string() + ": " + r.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the pull request before you retry.")
      env.exitcode(1)
    end
