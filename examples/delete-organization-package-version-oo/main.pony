use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"
use ut = "uri/template"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 5 then error end
      let org = env.args(1)?
      let name = env.args(2)?
      if (org == "") or (name == "") then error end
      if env.args(4)? != "--delete-version" then error end
      let id = env.args(3)?.i64()?
      if (id <= 0) or (id.string() != env.args(3)?) then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetOrganizationPackage(org, ContainerPackage, name, creds)
              .next[None]({(result: OrganizationPackageOrError) =>
                match \exhaustive\ result
                | let pkg: OrganizationPackage =>
                  if not _MatchesTarget(pkg, org, name) then
                    env.err.print("Unexpected package URL.")
                    env.exitcode(1)
                  else
                    pkg.delete_version(id).next[None](PrintResult~apply(env))
                  end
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
        "Usage: delete-organization-package-version-oo ORG NAME" +
        " VERSION_ID --delete-version")
      env.exitcode(1)
    end

primitive _MatchesTarget
  fun apply(pkg: OrganizationPackage, org: String, name: String): Bool =>
    try
      let template =
        "https://api.github.com/orgs{/org}/packages/container{/name}"
      let tpl = ut.URITemplateParse(template) as ut.URITemplate
      let vars = ut.URITemplateVariables
        .> set("org", org)
        .> set("name", name)
      pkg.url == tpl.expand(vars)
    else
      false
    end

primitive PrintResult
  """
  Reports the deletion.
  """
  fun apply(env: Env, result: DeletedOrError) =>
    match \exhaustive\ result
    | Deleted => env.out.print("Package version deleted.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
