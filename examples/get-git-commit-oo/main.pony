use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    let sha = "3606d61cf432ab78c69fa1dde7d1cc76d7b85e5d"
    GitHub(creds).get_repo("ponylang", "ponyc")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_git_commit(sha).next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Print the commit SHA, root tree SHA and parent SHAs in order.
  """
  fun apply(env: Env, result: GitCommitObjectOrError) =>
    match \exhaustive\ result
    | let commit: GitCommitObject =>
      env.out.print(commit.sha)
      env.out.print(commit.tree_sha)
      for parent in commit.parent_shas.values() do
        env.out.print(parent)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
