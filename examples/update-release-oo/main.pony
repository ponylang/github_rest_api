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
      let release_id = env.args(3)?.i64()?
      if (release_id <= 0) or (owner == "") or (repo == "") then error end
      let name = env.args(4)?
      if name == "" then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetRelease(owner, repo, release_id, creds).next[None](
              {(result: ReleaseOrError) =>
                match \exhaustive\ result
                | let release: Release =>
                  release.update(where new_name = name)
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
      env.err.print("Usage: update-release-oo OWNER REPO RELEASE_ID NAME")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the web address of the release.
  """
  fun apply(env: Env, result: ReleaseOrError) =>
    match \exhaustive\ result
    | let release: Release =>
      env.out.print(release.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
