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
      if (owner == "") or (repo == "") or (number <= 0) or (sha == "") then
        error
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
                  pr.merge(sha, SquashMerge)
                    .next[None](PrintResult~apply(env))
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
        "Usage: merge-pull-request-oo OWNER REPO PULL_NUMBER HEAD_SHA")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Prints the resulting commit SHA, GitHub's message or a request error.
  """
  fun apply(env: Env, result: PullRequestMergeResultOrError) =>
    match \exhaustive\ result
    | let r: PullRequestMergeResult =>
      if r.merged then
        env.out.print("Merged at " + r.sha)
      else
        env.err.print(r.message)
        env.exitcode(1)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("Check the pull request before you retry.")
      env.exitcode(1)
    end
