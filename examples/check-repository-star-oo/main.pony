use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 3 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      if (owner == "") or (repo == "") then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None](CheckFetched~apply(env))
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
      env.err.print("Usage: check-repository-star-oo OWNER REPO")
      env.exitcode(1)
    end

primitive CheckFetched
  """
  Checks whether the fetched repository is starred.
  """
  fun apply(env: Env, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repository: Repository =>
      repository.is_starred().next[None](PrintResult~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints whether the repository is starred.
  """
  fun apply(env: Env, result: BoolOrError) =>
    match \exhaustive\ result
    | let starred: Bool =>
      env.out.print(if starred then "Starred" else "Not starred" end)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
