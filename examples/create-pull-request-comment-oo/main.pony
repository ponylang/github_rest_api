use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 5 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      if (number <= 0) or (owner == "") or (repo == "") then error end
      let body = env.args(4)?
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetPullRequest(owner, repo, number, creds).next[None](
              {(result: PullRequestOrError) =>
                match \exhaustive\ result
                | let pr: PullRequest =>
                  pr.create_comment(body).next[None](PrintResult~apply(env))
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
        "Usage: create-pull-request-comment-oo OWNER REPO NUMBER BODY")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the web address of the new comment.
  """
  fun apply(env: Env, result: IssueCommentOrError) =>
    match \exhaustive\ result
    | let comment: IssueComment =>
      env.out.print(comment.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
