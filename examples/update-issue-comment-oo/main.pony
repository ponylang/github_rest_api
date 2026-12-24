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
      let id = env.args(3)?.i64()?
      if (id <= 0) or (owner == "") or (repo == "") then error end
      let body = env.args(4)?
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetIssueComment(owner, repo, id, creds).next[None](
              {(result: IssueCommentOrError) =>
                match \exhaustive\ result
                | let comment: IssueComment =>
                  comment.update(body).next[None](PrintResult~apply(env))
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
      env.err.print("Usage: update-issue-comment-oo OWNER REPO COMMENT_ID BODY")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the web address of the updated comment.
  """
  fun apply(env: Env, result: IssueCommentOrError) =>
    match \exhaustive\ result
    | let comment: IssueComment =>
      env.out.print(comment.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
