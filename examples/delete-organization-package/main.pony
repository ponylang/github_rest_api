use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 4 then error end
      let org = env.args(1)?
      let name = env.args(2)?
      if (org == "") or (name == "") then error end
      if env.args(3)? != "--delete-package" then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            DeleteOrganizationPackage(org, ContainerPackage, name, creds)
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
        "Usage: delete-organization-package ORG NAME" +
        " --delete-package")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Reports the deletion.
  """
  fun apply(env: Env, result: DeletedOrError) =>
    match \exhaustive\ result
    | Deleted => env.out.print("Package deleted.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
