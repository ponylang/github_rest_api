use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 6 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      let review_id = env.args(4)?.i64()?
      let body = env.args(5)?
      if (owner == "") or (repo == "") or (number <= 0) or
        (review_id <= 0) or (body == "") or
        (number.string() != env.args(3)?) or
        (review_id.string() != env.args(4)?)
      then
        error
      end
      for part in [owner; repo].values() do
        if (part == ".") or (part == "..") or part.contains("/") then
          error
        end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetPullRequestReview(owner, repo, number, review_id, creds)
              .next[None]({(result: PullRequestReviewOrError) =>
                match \exhaustive\ result
                | let review: PullRequestReview =>
                  if _MatchesTarget(
                    owner,
                    repo,
                    number,
                    review_id,
                    review.pull_request_url,
                    review.id)
                  then
                    review.update(body).next[None](PrintResult~apply(env))
                  else
                    env.err.print("The lookup returned a different target.")
                    env.exitcode(1)
                  end
                | let _: RequestError =>
                  env.err.print("Could not fetch the review.")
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
        "Usage: update-pull-request-review-oo " +
          "OWNER REPO PULL_NUMBER REVIEW_ID BODY")
      env.exitcode(1)
    end

primitive _MatchesTarget
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    requested: I64,
    url: String,
    returned: I64)
    : Bool
  =>
    if requested != returned then return false end
    let expected: String val =
      "https://api.github.com/repos/" + owner + "/" + repo
    url == (expected + "/pulls/" + number.string())

primitive PrintResult
  """
  Prints the updated review's ID and URL.
  """
  fun apply(env: Env, result: PullRequestReviewOrError) =>
    match \exhaustive\ result
    | let r: PullRequestReview =>
      env.out.print("Updated #" + r.id.string() + ": " + r.html_url)
    | let _: RequestError =>
      env.err.print("Could not confirm the update.")
      env.err.print("Check the pull request before you retry.")
      env.exitcode(1)
    end
