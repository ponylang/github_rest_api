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
      let number = env.args(3)?.i64()?
      let title = env.args(4)?
      if (number <= 0) or (owner == "") or (repo == "") or (title == "") then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None](FetchMilestone~apply(env, number, title))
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
      env.err.print("Usage: update-milestone-oo OWNER REPO NUMBER TITLE")
      env.exitcode(1)
    end

primitive FetchMilestone
  """
  Fetches the milestone from the repository.
  """
  fun apply(env: Env, number: I64, title: String, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repository: Repository =>
      repository.get_milestone(number)
        .next[None](UpdateFetched~apply(env, title))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive UpdateFetched
  """
  Updates the fetched milestone's title.
  """
  fun apply(env: Env, title: String, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let ms: Milestone =>
      ms.update(where new_title = title).next[None](PrintMilestone~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintMilestone
  """
  Prints the updated milestone's number and title.
  """
  fun apply(env: Env, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let ms: Milestone =>
      env.out.print("Updated #" + ms.number.string() + ": " + ms.title)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
