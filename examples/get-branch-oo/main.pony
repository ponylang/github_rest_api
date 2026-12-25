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
          repo.get_branch("main").next[None](PrintBranch~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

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
