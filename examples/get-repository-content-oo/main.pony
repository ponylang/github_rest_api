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
          repo.get_content("examples/get-branch", "main")
            .next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  List the directory entries or show what GitHub found at the path.
  """
  fun apply(env: Env, result: RepositoryContentOrError) =>
    match \exhaustive\ result
    | let entries: Array[RepositoryDirectoryEntry] val =>
      for entry in entries.values() do
        env.out.print(entry.kind + " " + entry.path)
      end
    | let file: RepositoryFile => env.out.print("file " + file.path)
    | let link: RepositorySymlink => env.out.print("symlink " + link.path)
    | let sub: RepositorySubmodule => env.out.print("submodule " + sub.path)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
