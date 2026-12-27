use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetGitReference("ponylang", "github_rest_api", "tags/0.16.0", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Print the reference name, object type and SHA for each result.
  """
  fun apply(env: Env, result: GitReferenceOrError) =>
    match \exhaustive\ result
    | let item: GitReference =>
      env.out.print(
        item.reference + " " + item.object_type + " " + item.object_sha)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
