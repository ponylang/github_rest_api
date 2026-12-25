use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetBranch("ponylang", "github_rest_api", "main", creds)
      .next[None]({(result: BranchOrError) =>
        match \exhaustive\ result
        | let branch: Branch =>
          branch.get_commit().next[None](PrintCommit~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintCommit
  """
  Prints the commit SHA and author name.
  """
  fun apply(env: Env, result: CommitOrError) =>
    match \exhaustive\ result
    | let commit: Commit =>
      env.out.print(commit.sha + " (" + commit.git_commit.author.name + ")")
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
