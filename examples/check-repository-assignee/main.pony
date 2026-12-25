use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    CheckRepositoryAssignee("ponylang", "github_rest_api", "SeanTAllen", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints whether the user can be assigned.
  """
  fun apply(env: Env, result: BoolOrError) =>
    match \exhaustive\ result
    | let assignable: Bool =>
      env.out.print(if assignable then "Assignable" else "Not assignable" end)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
