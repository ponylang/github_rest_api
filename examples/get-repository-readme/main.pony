use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryReadme("ponylang", "github_rest_api", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Print the README path, size in bytes and content encoding.
  """
  fun apply(env: Env, result: RepositoryFileOrError) =>
    match \exhaustive\ result
    | let file: RepositoryFile =>
      env.out.print(
        file.path + " " + file.size.string() + " bytes " + file.encoding)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
