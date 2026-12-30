use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryLicense("ponylang", "github_rest_api", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Print the path, license key, size in bytes and content encoding.
  """
  fun apply(env: Env, result: RepositoryLicenseOrError) =>
    match \exhaustive\ result
    | let data: RepositoryLicense =>
      let file = data.file
      env.out.print(
        file.path + " " + data.license.key + " " + file.size.string() +
          " bytes " + file.encoding)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
