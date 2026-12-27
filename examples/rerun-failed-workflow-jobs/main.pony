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
      let id = env.args(3)?.i64()?
      if (id <= 0) or (id.string() != env.args(3)?) then error end
      if env.args(4)? != "rerun-failed-jobs" then error end
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            RerunFailedWorkflowJobs(owner, repo, id, creds)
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
        "Usage: rerun-failed-workflow-jobs " +
          "OWNER REPO RUN_ID rerun-failed-jobs")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Print GitHub's confirmation or a request error.
  """
  fun apply(env: Env, result: WorkflowRunRequestOrError) =>
    match \exhaustive\ result
    | WorkflowRunRequestAccepted =>
      env.out.print("GitHub accepted the request. Check the run for updates.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the run before you retry.")
      env.exitcode(1)
    end
