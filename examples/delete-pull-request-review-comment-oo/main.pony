use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 4 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      let comment_id = env.args(3)?.i64()?
      if (owner == "") or (repo == "") or (comment_id <= 0) then error end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GitHub(creds).get_repo(owner, repo)
              .next[None](FetchReviewComment~apply(env, comment_id))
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
        "Usage: delete-pull-request-review-comment-oo OWNER REPO COMMENT_ID")
      env.exitcode(1)
    end

primitive FetchReviewComment
  """
  Fetches the review comment from the repository.
  """
  fun apply(env: Env, comment_id: I64, result: RepositoryOrError) =>
    match \exhaustive\ result
    | let repository: Repository =>
      repository.get_pull_request_review_comment(comment_id)
        .next[None](DeleteFetched~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive DeleteFetched
  """
  Deletes the fetched review comment.
  """
  fun apply(env: Env, result: PullRequestReviewCommentOrError) =>
    match \exhaustive\ result
    | let comment: PullRequestReviewComment =>
      comment.delete().next[None](PrintResult~apply(env))
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintResult
  """
  Reports the review comment deletion.
  """
  fun apply(env: Env, result: DeletedOrError) =>
    match \exhaustive\ result
    | Deleted => env.out.print("Review comment deleted.")
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
