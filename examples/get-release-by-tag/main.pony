use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetReleaseByTag("ponylang", "github_rest_api", "0.16.0", creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the tag and web address of each release.
  """
  fun apply(env: Env, result: ReleaseOrError) =>
    match \exhaustive\ result
    | let release: Release =>
      env.out.print(release.tag_name + " " + release.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
