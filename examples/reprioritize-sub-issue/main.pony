use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if (env.args.size() != 8) or (env.args(7)? != "move") then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = _PositiveID(env.args(3)?)?
      let child_id = _PositiveID(env.args(4)?)?
      let sibling_id = _PositiveID(env.args(6)?)?
      if child_id == sibling_id then error end
      let position: SubIssuePosition =
        match env.args(5)?
        | "before" => BeforeSubIssue(sibling_id)
        | "after" => AfterSubIssue(sibling_id)
        else error
        end
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            ReprioritizeSubIssue(
              owner,
              repo
              where number = number,
              sub_issue_id = child_id,
              position = position,
              creds = creds)
              .next[None](PrintResult~apply(env))
          | let failure: ct.ValidationFailure =>
            for msg in failure.errors().values() do env.err.print(msg) end
            env.exitcode(1)
          end
          return
        end
      end
      env.err.print("Set GITHUB_TOKEN to a personal access token.")
      env.exitcode(1)
    else
      env.err.print(
        "Usage: reprioritize-sub-issue OWNER REPO PARENT_NUMBER " +
          "CHILD_ID before|after SIBLING_ID move")
      env.exitcode(1)
    end

primitive _PositiveID
  fun apply(value: String): I64 ? =>
    let id = value.i64()?
    if (id <= 0) or (id.string() != value) then error end
    id

primitive PrintResult
  """
  Print the URL of the issue in GitHub's response.
  """
  fun apply(env: Env, result: IssueOrError) =>
    match \exhaustive\ result
    | let issue: Issue => env.out.print(issue.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the order before you retry.")
      env.exitcode(1)
    end
