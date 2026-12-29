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
            GitHub(creds).get_repo(owner, repo)
              .next[None]({(result: RepositoryOrError) =>
                match \exhaustive\ result
                | let repository: Repository =>
                  if not _MatchesTarget(owner, repo, repository.url) then
                    env.err.print("The lookup returned a different target.")
                    env.exitcode(1)
                  else
                    repository.is_collaborator(username)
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
        "Usage: check-repository-collaborator-oo OWNER REPO USERNAME")
      env.exitcode(1)
    end

primitive _MatchesTarget
  fun apply(owner: String, repo: String, url: String): Bool =>
    let expected: String val =
      "https://api.github.com/repos/" + owner + "/" + repo
    url == expected

primitive PrintResult
  """
  Explain what a 404 response can mean.
  """
  fun apply(env: Env, result: BoolOrError) =>
    match \exhaustive\ result
    | let member: Bool =>
      if member then
        env.out.print("GitHub lists this account as a collaborator.")
      else
        env.out.print(
          "The account may not be a collaborator. " +
          "The repository may be missing or inaccessible to the token owner.")
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
