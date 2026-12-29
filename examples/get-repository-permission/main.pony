use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 4 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let username = env.args(3)?
      for part in [owner; repo; username].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetRepositoryPermission(owner, repo, username, creds)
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
      env.err.print("Usage: get-repository-permission OWNER REPO USERNAME")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Print the base permission and the highest role.
  """
  fun apply(env: Env, result: RepositoryPermissionOrError) =>
    match \exhaustive\ result
    | let access: RepositoryPermission =>
      env.out.print(access.permission + " " + access.role_name)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
