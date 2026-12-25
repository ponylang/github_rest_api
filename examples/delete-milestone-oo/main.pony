use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 4 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      if (number <= 0) or (owner == "") or (repo == "") then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None](FetchMilestone~apply(env, number))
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
      env.err.print("Usage: delete-milestone-oo OWNER REPO NUMBER")
      env.exitcode(1)
    end

primitive FetchMilestone
  """
  Fetches the milestone from the repository.
  """
  fun apply(env: Env, number: I64, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repository: Repository =>
      repository.get_milestone(number).next[None](DeleteFetched~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive DeleteFetched
  """
  Deletes the fetched milestone.
  """
  fun apply(env: Env, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let ms: Milestone =>
      ms.delete().next[None](PrintResult~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintResult
  """
  Reports the milestone deletion.
  """
  fun apply(env: Env, result: DeletedOrError) =>
    match \exhaustive\ result
    | Deleted => env.out.print("Milestone deleted.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
