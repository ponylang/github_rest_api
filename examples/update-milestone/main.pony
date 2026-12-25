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
      let title = env.args(4)?
      if (number <= 0) or (owner == "") or (repo == "") or (title == "") then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            UpdateMilestone(owner, repo, number, creds where title = title)
              .next[None](PrintMilestone~apply(env))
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
      env.err.print("Usage: update-milestone OWNER REPO NUMBER TITLE")
      env.exitcode(1)
    end

primitive PrintMilestone
  """
  Prints the updated milestone's number and title.
  """
  fun apply(env: Env, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let ms: Milestone =>
      env.out.print("Updated #" + ms.number.string() + ": " + ms.title)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
