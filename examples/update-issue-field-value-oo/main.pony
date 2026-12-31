use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if (env.args.size() != 7) or (env.args(6)? != "update") then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      let field_id = env.args(4)?.i64()?
      let choice = env.args(5)?
      if choice == "" then error end
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
      end
      if (number <= 0) or (number.string() != env.args(3)?) then
        error
      end
      if (field_id <= 0) or (field_id.string() != env.args(4)?) then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetIssue(owner, repo, number, creds)
              .next[None]({(result: IssueOrError) =>
                match \exhaustive\ result
                | let issue: Issue =>
                  if not _MatchesTarget(
                    owner, repo, issue.repository_url, number, issue.number)
                  then
                    env.err.print("The lookup returned a different target.")
                    env.exitcode(1)
                  else
                    issue.update_field_value(field_id, choice)
                      .next[None](PrintResult~apply(env))
                  end
                | let e: RequestError =>
                  env.err.print(e.message())
                  env.exitcode(1)
                end
              })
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
        "Usage: update-issue-field-value-oo OWNER REPO " +
          "ISSUE_NUMBER FIELD_ID OPTION_NAME update")
      env.exitcode(1)
    end

primitive _MatchesTarget
  fun apply(
    owner: String,
    repo: String,
    url: String,
    requested: I64,
    returned: I64)
    : Bool
  =>
    if requested != returned then return false end
    let expected: String val =
      "https://api.github.com/repos/" + owner + "/" + repo
    url == expected

primitive PrintResult
  """
  Print the number of field values that GitHub returned.
  """
  fun apply(env: Env, result: IssueFieldValuesOrError) =>
    match \exhaustive\ result
    | let fields: Array[IssueFieldValue] val =>
      env.out.print("Field values returned: " + fields.size().string())
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the issue's field values before you retry.")
      env.exitcode(1)
    end
