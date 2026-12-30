use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_license().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
