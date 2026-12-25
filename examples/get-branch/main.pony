use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetBranch("ponylang", "github_rest_api", "main", creds)
      .next[None](PrintBranch~apply(env))

primitive PrintBranch
  """
  Prints the branch name, protection status, and tip commit SHA.
  """
  fun apply(env: Env, result: BranchOrError) =>
    match \exhaustive\ result
    | let branch: Branch =>
      env.out.print(
        branch.name + " (protected: " + branch.protected.string() + "): " +
          branch.commit_sha)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
