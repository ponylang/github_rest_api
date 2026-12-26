use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 8 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let number = env.args(3)?.i64()?
      let commit_id = env.args(4)?
      let path = env.args(5)?
      let line = env.args(6)?.i64()?
      let body = env.args(7)?
      if (owner == "") or (repo == "") or (number <= 0) or
        (commit_id == "") or (path == "") or (line <= 0) or (body == "")
      then
        error
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None](
                FetchPullRequest~apply(
                  env, number, body, commit_id, path, line))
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
        "Usage: create-pull-request-review-comment-oo " +
          "OWNER REPO PULL_NUMBER COMMIT_ID PATH LINE BODY")
      env.exitcode(1)
    end

primitive FetchPullRequest
  """
  Fetches the pull request from the repository.
  """
  fun apply(
    env: Env,
    number: I64,
    body: String,
    commit_id: String,
    path: String,
    line: I64,
    result: RepositoryOrError)
  =>
    match \exhaustive\ result
    | let repository: Repository =>
      repository.get_pull_request(number)
        .next[None](PostReviewComment~apply(env, body, commit_id, path, line))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PostReviewComment
  """
  Creates the inline review comment on the fetched pull request.
  """
  fun apply(
    env: Env,
    body: String,
    commit_id: String,
    path: String,
    line: I64,
    result: PullRequestOrError)
  =>
    match \exhaustive\ result
    | let pr: PullRequest =>
      pr.create_review_comment(body, commit_id, path, LineComment(line))
        .next[None](PrintReviewComment~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintReviewComment
  """
  Prints the created review comment's ID and HTML URL.
  """
  fun apply(env: Env, result: PullRequestReviewCommentOrError) =>
    match \exhaustive\ result
    | let c: PullRequestReviewComment =>
      env.out.print("Created #" + c.id.string() + ": " + c.html_url)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
