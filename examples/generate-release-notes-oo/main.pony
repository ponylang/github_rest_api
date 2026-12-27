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
      let tag_name = env.args(3)?
      if tag_name == "" then error end
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None]({(result: RepositoryOrError) =>
                match \exhaustive\ result
                | let repository: Repository =>
                  let expected: String val =
                    "https://api.github.com/repos/" + owner + "/" + repo +
                      "/releases{/id}"
                  if repository.releases_url != expected then
                    env.err.print("The release URL differs from the target.")
                    env.exitcode(1)
                  else
                    repository.generate_release_notes(tag_name)
                      .next[None](PrintResult~apply(env))
                  end
                | let _: RequestError =>
                  env.err.print("Repository lookup failed.")
                  env.exitcode(1)
                end
              })
          | let _: ct.ValidationFailure =>
            env.err.print("Invalid GitHub token.")
            env.exitcode(1)
          end
          return
        end
      end
      env.err.print("Set GITHUB_TOKEN to a personal access token.")
      env.exitcode(1)
    else
      env.err.print("Usage: generate-release-notes-oo OWNER REPO TAG")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Report the size of the Markdown without printing private content.
  """
  fun apply(env: Env, result: GeneratedReleaseNotesOrError) =>
    match \exhaustive\ result
    | let notes: GeneratedReleaseNotes =>
      env.out.print(notes.body.size().string() + " bytes")
    | let _: RequestError =>
      env.err.print("Could not generate release notes.")
      env.exitcode(1)
    end
