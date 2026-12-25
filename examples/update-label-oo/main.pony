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
      let name = env.args(3)?
      let new_name = env.args(4)?
      if (owner == "") or (repo == "") or (name == "") or (new_name == "") then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetLabel(owner, repo, name, creds).next[None](
              {(result: LabelOrError) =>
                match \exhaustive\ result
                | let label: Label =>
                  label.update(where new_name = new_name)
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
      env.err.print("Usage: update-label-oo OWNER REPO NAME NEW_NAME")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the updated label name and color.
  """
  fun apply(env: Env, result: LabelOrError) =>
    match \exhaustive\ result
    | let label: Label =>
      env.out.print(label.name + " #" + label.color)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
