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
      let title = env.args(3)?
      if (owner == "") or (repo == "") or (title == "") then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None](CreateInRepo~apply(env, title))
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
      env.err.print("Usage: create-milestone-oo OWNER REPO TITLE")
      env.exitcode(1)
    end

primitive CreateInRepo
  """
  Creates a milestone in the fetched repository.
  """
  fun apply(env: Env, title: String, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repository: Repository =>
      repository.create_milestone(title).next[None](PrintMilestone~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintMilestone
  """
  Prints the created milestone's number and title.
  """
  fun apply(env: Env, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let ms: Milestone =>
      env.out.print("Created #" + ms.number.string() + ": " + ms.title)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
