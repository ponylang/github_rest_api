use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 5 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      let name = env.args(4)?
      if (owner == "") or (repo == "") or (number <= 0) or (name == "") then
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
                  issue.remove_label(name).next[None](PrintResult~apply(env))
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
        "Usage: remove-issue-label-oo OWNER REPO ISSUE_NUMBER LABEL_NAME")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the labels that GitHub returns after the change.
  """
  fun apply(env: Env, result: IssueLabelsOrError) =>
    match \exhaustive\ result
    | let labels: Array[Label] val =>
      env.out.print("Labels returned: " + labels.size().string())
      for label in labels.values() do env.out.print(label.name) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the labels before you retry.")
      env.exitcode(1)
    end
