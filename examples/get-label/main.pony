use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetLabel("ponylang", "github_rest_api", "changelog - added", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the name and color of the label.
  """
  fun apply(env: Env, result: LabelOrError) =>
    match \exhaustive\ result
    | let label: Label =>
      env.out.print(label.name + " #" + label.color)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
