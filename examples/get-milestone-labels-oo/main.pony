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
      repo.get_milestone(1).next[None](ListLabels~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive ListLabels
  """
  Lists labels for the fetched milestone.
  """
  fun apply(env: Env, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let ms: Milestone =>
      ms.get_labels().next[None](PrintLabels~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintLabels
  """
  Prints the name of each label on the page.
  """
  fun apply(env: Env, result: (PaginatedList[Label] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Label] =>
      for lbl in page.results.values() do env.out.print(lbl.name) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
