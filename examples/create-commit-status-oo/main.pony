use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 6 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let sha = env.args(3)?
      let context = env.args(4)?
      if (owner == "") or (repo == "") or (sha == "") or (context == "") then
        error
      end
      let state: CommitStatusState =
        match env.args(5)?
        | "pending" => StatePending
        | "success" => StateSuccess
        | "failure" => StateFailure
        | "error" => StateError
        else error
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
                  repository.create_commit_status(sha, state, context)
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
        "Usage: create-commit-status-oo OWNER REPO SHA CONTEXT STATE")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the new report ID and state.
  """
  fun apply(env: Env, result: CommitStatusOrError) =>
    match \exhaustive\ result
    | let status: CommitStatus =>
      env.out.print(status.id.string() + " " + status.state)
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the commit status history before retrying.")
      env.exitcode(1)
    end
