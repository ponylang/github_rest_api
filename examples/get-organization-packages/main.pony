use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    for v in env.vars.values() do
      if v.at("GITHUB_TOKEN=", 0) then
        match \exhaustive\ MakeGitHubToken(v.substring(13))
        | let token: GitHubToken =>
          lookup(env, Credentials(TCPConnectAuth(env.root), token))
        | let failure: ct.ValidationFailure =>
          for msg in failure.errors().values() do env.err.print(msg) end
          env.exitcode(1)
        end
        return
      end
    end
    env.err.print("Set GITHUB_TOKEN to a personal access token.")
    env.exitcode(1)

  fun lookup(env: Env, creds: Credentials) =>
    GetOrganizationPackages(
      "ponylang", ContainerPackage, creds where visibility = PublicPackage)
      .next[None](
        {(result: (PaginatedList[OrganizationPackage] | RequestError)) =>
          match \exhaustive\ result
          | let page: PaginatedList[OrganizationPackage] =>
            for pkg in page.results.values() do
              if pkg.visibility == "public" then env.out.print(pkg.name) end
            end
          | let e: RequestError =>
            env.err.print(e.message())
            env.exitcode(1)
          end
        })
