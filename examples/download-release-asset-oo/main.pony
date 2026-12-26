use "../../github_rest_api"
use "../../github_rest_api/request"
use "files"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetReleaseAsset("ponylang", "corral", 394959223, creds)
      .next[None]({(result: AssetOrError) =>
        match \exhaustive\ result
        | let asset: Asset => Download(env, asset)
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive Download
  """
  Give the asset an empty file in a new temporary directory.
  """
  fun apply(env: Env, asset: Asset) =>
    try
      let dir = FilePath.mkdtemp(FileAuth(env.root), "checksum.")?
      let path = dir.join("corral.sha512")?
      let file = recover iso File(path) end
      asset.download(consume file)
        .next[None](PrintChecksum~apply(env, dir, path, asset.size))
    else
      env.err.print("Could not prepare the temporary directory")
      env.exitcode(1)
    end

primitive PrintChecksum
  """
  Print the checksum and remove the temporary directory.
  """
  fun apply(
    env: Env,
    dir: FilePath,
    path: FilePath,
    expected: I64,
    result: DownloadResult)
  =>
    match \exhaustive\ result
    | let count: USize =>
      let file = File.open(path)
      if file.valid() and (count.i64() == expected) and (count <= 256) then
        let checksum = file.read_string(count)
        if checksum.size() == count then
          env.out.write(consume checksum)
        else
          env.err.print("Could not read the checksum")
          env.exitcode(1)
        end
      else
        env.err.print("Missing checksum file or unexpected size")
        env.exitcode(1)
      end
      file.dispose()
    | let e: (RequestError | DownloadWriteFailed) =>
      env.err.print(e.message())
      env.exitcode(1)
    end
    if not dir.remove() then
      env.err.print("Could not remove the temporary directory")
      env.exitcode(1)
    end
