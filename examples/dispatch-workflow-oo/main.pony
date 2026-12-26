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
      let workflow = env.args(3)?
      let git_ref = env.args(4)?
      if (owner == "") or (repo == "") or (workflow == "") or (git_ref == "")
      then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetRepository(owner, repo, creds)
              .next[None]({(result: RepositoryOrError) =>
                match \exhaustive\ result
                | let repository: Repository =>
                  repository.dispatch_workflow(workflow, git_ref)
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
      env.err.print("Usage: dispatch-workflow-oo OWNER REPO WORKFLOW REF")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the run ID and a link to the run.
  """
  fun apply(env: Env, result: WorkflowDispatchOrError) =>
    match \exhaustive\ result
    | let run: WorkflowDispatch =>
      env.out.print(run.workflow_run_id.string() + " " + run.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check recent workflow runs before retrying.")
      env.exitcode(1)
    end
