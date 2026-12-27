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
          repo.get_matching_git_references("heads/")
            .next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Print the reference name, object type and SHA for each result.
  """
  fun apply(env: Env, result: GitReferencesOrError) =>
    match \exhaustive\ result
    | let refs: Array[GitReference] val =>
      for item in refs.values() do
        env.out.print(
          item.reference + " " + item.object_type + " " + item.object_sha)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
