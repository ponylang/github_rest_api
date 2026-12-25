use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequest("ponylang", "github_rest_api", 272, creds)
      .next[None]({(result: PullRequestOrError) =>
        match \exhaustive\ result
        | let pr: PullRequest =>
          pr.is_merged().next[None](PrintMergeStatus~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintMergeStatus
  """
  Prints whether the pull request has been merged.
  """
  fun apply(env: Env, result: BoolOrError) =>
    match \exhaustive\ result
    | let merged: Bool =>
      env.out.print(if merged then "Merged" else "Not merged" end)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
