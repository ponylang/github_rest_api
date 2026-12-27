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
      let sha = env.args(4)?
      if (number <= 0) or (number.string() != env.args(3)?) then
        error
      end
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      if sha.size() != 40 then error end
      for c in sha.values() do
        if not (((c >= '0') and (c <= '9')) or
          ((c >= 'a') and (c <= 'f')) or ((c >= 'A') and (c <= 'F')))
        then
          error
        end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetPullRequest(owner, repo, number, creds)
              .next[None]({(result: PullRequestOrError) =>
                match \exhaustive\ result
                | let pr: PullRequest =>
                  if not _MatchesTarget(
                    owner, repo, pr.url, number, pr.number)
                  then
                    env.err.print("The lookup returned a different target.")
                    env.exitcode(1)
                  else
                    pr.update_branch(sha)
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
        "Usage: update-pull-request-branch-oo " +
          "OWNER REPO NUMBER EXPECTED_HEAD_SHA")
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
    url == (expected + "/pulls/" + requested.string())

primitive PrintResult
  """
  Print the acknowledgement or request error.
  """
  fun apply(env: Env, result: PullRequestBranchUpdateOrError) =>
    match \exhaustive\ result
    | let _: PullRequestBranchUpdate =>
      env.out.print("GitHub accepted the request. Check the branch.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the branch before you retry.")
      env.exitcode(1)
    end
