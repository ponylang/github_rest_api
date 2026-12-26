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
          if pkg.visibility != "public" then
            env.err.print("Expected a public package.")
            env.exitcode(1)
            return
          end
          env.out.print(pkg.name)
          match \exhaustive\ pkg.version_count
          | let count: I64 => env.out.print("Versions: " + count.string())
          | None => env.out.print("Version count unavailable")
          end
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })
