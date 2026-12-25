use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetReleaseAsset("ponylang", "ponyc", 740854251, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the file name and download address of the release asset.
  """
  fun apply(env: Env, result: AssetOrError) =>
    match \exhaustive\ result
    | let asset: Asset =>
      env.out.print(asset.name + " " + asset.browser_download_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
