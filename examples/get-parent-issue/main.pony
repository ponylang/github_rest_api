use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetParentIssue("dotnet", "runtime", 140005, creds)
      .next[None](PrintParent~apply(env))

primitive PrintParent
  """
  Print the parent's URL, which includes its repository and issue number.
  """
  fun apply(env: Env, result: IssueOrError) =>
    match \exhaustive\ result
    | let parent: Issue => env.out.print(parent.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
