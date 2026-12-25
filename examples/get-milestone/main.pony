use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetMilestone("ponylang", "ponyc", 1, creds)
      .next[None](PrintMilestone~apply(env))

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
