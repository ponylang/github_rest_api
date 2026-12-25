use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "ponyc")
      .next[None](ListMilestones~apply(env))

primitive ListMilestones
  """
  Lists milestones for the fetched repository.
  """
  fun apply(env: Env, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repo: Repository =>
      repo.get_milestones(where state = StateAll)
        .next[None](PrintMilestones~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintMilestones
  """
  Prints the number, state, and title of each milestone on the page.
  """
  fun apply(env: Env, result: (PaginatedList[Milestone] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Milestone] =>
      for ms in page.results.values() do
        env.out.print(
          "#" + ms.number.string() + " [" + ms.state + "] " + ms.title)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
