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
          repo.get_content("").next[None](ReadBlob~apply(env, repo))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive ReadBlob
  """
  Look up the SHA of README.md in the root directory.
  """
  fun apply(env: Env, repo: Repository, result: RepositoryContentOrError) =>
    match result
    | let entries: Array[RepositoryDirectoryEntry] val =>
      for entry in entries.values() do
        if (entry.path == "README.md") and (entry.kind == "file") then
          repo.get_git_blob(entry.sha).next[None](PrintResult~apply(env))
          return
        end
      end
      env.err.print("No README.md file in the listing")
    | let e: RequestError => env.err.print(e.message())
    else
      env.err.print("Expected a directory listing")
    end
    env.exitcode(1)

primitive PrintResult
  """
  Print the blob SHA, byte count and encoding.
  """
  fun apply(env: Env, result: GitBlobOrError) =>
    match \exhaustive\ result
    | let blob: GitBlob =>
      env.out.print(blob.sha + " " + blob.size.string() + " " + blob.encoding)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
