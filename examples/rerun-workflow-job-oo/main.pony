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
      let raw = env.args(3)?
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      if env.args(4)? != "rerun-job" then error end
      let id = raw.i64()?
      if (id <= 0) or (raw != id.string()) then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None]({(result: RepositoryOrError) =>
                match \exhaustive\ result
                | let repository: Repository =>
                  if not _MatchesTarget(owner, repo, repository.url) then
                    env.err.print("The lookup returned a different target.")
                    env.exitcode(1)
                  else
                    repository.rerun_workflow_job(id)
                      .next[None](PrintResult~apply(env))
                  end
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
      env.err.print("Usage: rerun-workflow-job-oo OWNER REPO JOB_ID rerun-job")
      env.exitcode(1)
    end

primitive _MatchesTarget
  fun apply(owner: String, repo: String, url: String): Bool =>
    let expected: String val =
      "https://api.github.com/repos/" + owner + "/" + repo
    url == expected

primitive PrintResult
  """
  Print the rerun confirmation or request error.
  """
  fun apply(env: Env, result: WorkflowRunRequestOrError) =>
    match \exhaustive\ result
    | WorkflowRunRequestAccepted =>
      env.out.print("GitHub accepted the rerun request.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the run before you retry.")
      env.exitcode(1)
    end
