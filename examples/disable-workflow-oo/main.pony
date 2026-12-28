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
      if env.args(4)? != "disable" then error end
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetWorkflow(owner, repo, id.string(), creds)
              .next[None]({(result: WorkflowOrError) =>
                match \exhaustive\ result
                | let wf: Workflow =>
                  if not _MatchesTarget(owner, repo, wf.url, id, wf.id) then
                    env.err.print("The lookup returned a different target.")
                    env.exitcode(1)
                  else
                    wf.disable().next[None](PrintResult~apply(env))
                  end
                | let e: RequestError =>
                  env.err.print("Workflow lookup failed. " + e.message())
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
      env.err.print("Usage: disable-workflow-oo OWNER REPO WORKFLOW_ID disable")
      env.exitcode(1)
    end

primitive _MatchesTarget
  fun apply(
    owner: String,
    repo: String,
    url: String,
    requested: I64,
    returned: I64)
    : Bool
  =>
    if requested != returned then return false end
    let expected: String val =
      "https://api.github.com/repos/" + owner + "/" + repo
    url == (expected + "/actions/workflows/" + requested.string())

primitive PrintResult
  """
  Print GitHub's confirmation or a request error.
  """
  fun apply(env: Env, result: DeletedOrError) =>
    match \exhaustive\ result
    | Deleted =>
      env.out.print("Disabled the workflow.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the workflow before you retry.")
      env.exitcode(1)
    end
