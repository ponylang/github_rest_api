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
    GetOrganizationPackage(
      "ponylang",
      ContainerPackage,
      "nightly/ponyup-x86-64-unknown-linux",
      creds)
      .next[None]({(result: OrganizationPackageOrError) =>
        match \exhaustive\ result
        | let pkg: OrganizationPackage =>
          if pkg.visibility == "public" then
            pkg.get_versions().next[None](PrintResult~apply(env))
          else
            env.err.print("Expected a public package.")
            env.exitcode(1)
          end
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints each version ID and creation date.
  """
  fun apply(env: Env, result: (PaginatedList[PackageVersion] | RequestError)) =>
    match \exhaustive\ result
    | let versions: PaginatedList[PackageVersion] =>
      for v in versions.results.values() do
        env.out.print(v.id.string() + " " + v.created_at)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
