use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    let id =
      try
        if env.args.size() != 2 then error end
        let value = env.args(1)?.i64()?
        if value <= 0 then error end
        value
      else
        env.err.print("Usage: get-organization-package-version-oo VERSION_ID")
        env.exitcode(1)
        return
      end
    for v in env.vars.values() do
      if v.at("GITHUB_TOKEN=", 0) then
        match \exhaustive\ MakeGitHubToken(v.substring(13))
        | let token: GitHubToken =>
          lookup(env, id, Credentials(TCPConnectAuth(env.root), token))
        | let failure: ct.ValidationFailure =>
          for msg in failure.errors().values() do env.err.print(msg) end
          env.exitcode(1)
        end
        return
      end
    end
    env.err.print("Set GITHUB_TOKEN to a personal access token.")
    env.exitcode(1)

  fun lookup(env: Env, id: I64, creds: Credentials) =>
    GetOrganizationPackage(
      "ponylang",
      ContainerPackage,
      "nightly/ponyup-x86-64-unknown-linux",
      creds)
      .next[None]({(result: OrganizationPackageOrError) =>
        match \exhaustive\ result
        | let pkg: OrganizationPackage =>
          if pkg.visibility == "public" then
            pkg.get_version(id).next[None](PrintResult~apply(env))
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
  Prints the version name and any container tags.
  """
  fun apply(env: Env, result: PackageVersionOrError) =>
    match \exhaustive\ result
    | let version: PackageVersion =>
      env.out.print(version.name)
      match version.container_tags
      | let tags: Array[String] val =>
        for value in tags.values() do env.out.print(value) end
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
