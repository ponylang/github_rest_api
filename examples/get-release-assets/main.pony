use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetReleaseAssets("ponylang", "ponyc", 443423506, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the file name and download address of each release asset.
  """
  fun apply(env: Env, result: (PaginatedList[Asset] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Asset] =>
      for asset in page.results.values() do
        env.out.print(asset.name + " " + asset.browser_download_url)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
