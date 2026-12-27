use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetGitTree("ponylang", "github_rest_api", "main", creds, true)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Print the mode, object kind and path of each entry in a complete tree.
  """
  fun apply(env: Env, result: GitTreeOrError) =>
    match \exhaustive\ result
    | let tree: GitTree =>
      if tree.truncated then
        env.err.print("Incomplete tree. Fetch one directory at a time.")
        env.exitcode(1)
        return
      end
      for entry in tree.entries.values() do
        env.out.print(entry.mode + " " + entry.kind + " " + entry.path)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
