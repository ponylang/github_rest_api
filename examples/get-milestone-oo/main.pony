use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "ponyc")
      .next[None](FetchMilestone~apply(env))

primitive FetchMilestone
  """
  Fetches milestone #1 from the fetched repository.
  """
  fun apply(env: Env, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repo: Repository =>
      repo.get_milestone(1).next[None](PrintMilestone~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintMilestone
  """
  Prints the fetched milestone's number, state, and title.
  """
  fun apply(env: Env, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let ms: Milestone =>
      env.out.print(
        "#" + ms.number.string() + " [" + ms.state + "] " + ms.title)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
