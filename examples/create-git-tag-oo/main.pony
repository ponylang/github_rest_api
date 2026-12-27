use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 7 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let tag_name = env.args(3)?
      let message = env.args(5)?
      if (message == "") or (env.args(6)? != "create") then error end
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      if (tag_name == "") or tag_name.at("refs/", 0) then error end
      for part in tag_name.split("/").values() do
        if (part == "") or (part == ".") or (part == "..") then error end
      end
      let sha = env.args(4)?
      if sha.size() != 40 then error end
      for c in sha.values() do
        if not (((c >= '0') and (c <= '9')) or
          ((c >= 'a') and (c <= 'f')) or ((c >= 'A') and (c <= 'F')))
        then
          error
        end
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
                  if not _MatchesTarget(owner, repo, repository.url) then
                    env.err.print("The lookup returned a different target.")
                    env.exitcode(1)
                  else
                    repository.create_git_tag(tag_name, message, sha)
                      .next[None](PrintResult~apply(env))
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
        "Usage: create-git-tag-oo OWNER REPO NAME SHA MESSAGE create")
      env.exitcode(1)
    end

primitive _MatchesTarget
  fun apply(owner: String, repo: String, url: String): Bool =>
    let expected: String val =
      "https://api.github.com/repos/" + owner + "/" + repo
    url == expected

primitive PrintResult
  """
  Print the SHA of the new tag object.
  """
  fun apply(env: Env, result: GitTagOrError) =>
    match \exhaustive\ result
    | let item: GitTag =>
      env.out.print(item.sha)
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("GitHub may have created the tag object.")
      env.exitcode(1)
    end
