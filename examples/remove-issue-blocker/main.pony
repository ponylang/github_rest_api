use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if (env.args.size() != 6) or (env.args(5)? != "remove") then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      let blocker_id = env.args(4)?.i64()?
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
      end
      if (number <= 0) or (number.string() != env.args(3)?) then
        error
      end
      if (blocker_id <= 0) or (blocker_id.string() != env.args(4)?) then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            RemoveIssueBlocker(
              owner,
              repo
              where number = number,
              blocker_id = blocker_id,
              creds = creds)
              .next[None](PrintResult~apply(env))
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
        "Usage: remove-issue-blocker OWNER REPO ISSUE_NUMBER BLOCKER_ID remove")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Print the URL of the issue in GitHub's response.
  """
  fun apply(env: Env, result: IssueOrError) =>
    match \exhaustive\ result
    | let issue: Issue => env.out.print(issue.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the issue's blockers before you retry.")
      env.exitcode(1)
    end
