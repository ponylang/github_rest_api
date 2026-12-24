use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "ponyc")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_issue_comment(54069701).next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints the comment and its web address.
  """
  fun apply(env: Env, result: IssueCommentOrError) =>
    match \exhaustive\ result
    | let comment: IssueComment =>
      env.out.print(comment.html_url)
      env.out.print(comment.body)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
