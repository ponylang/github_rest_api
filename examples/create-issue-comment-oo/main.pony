use "../../github_rest_api"
use "../../github_rest_api/request"
use "cli"
use ct = "constrained_types"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    try
      let cs =
        CommandSpec.leaf(
          "create-issue-comment-oo",
          "Create a comment on a GitHub issue",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository")?
            OptionSpec.string(
              "repo",
              "Name of the repository")?
            OptionSpec.i64("issue", "Issue number")?
            OptionSpec.string(
              "comment",
              "Comment to add to the issue")?
            OptionSpec.string(
              "token",
              "GitHub personal access token")?
          ]
        )? .> add_help()?

      let cmd =
        match \exhaustive\ CommandParser(cs).parse(
          env.args, env.vars)
        | let c: Command =>
          c
        | let ch: CommandHelp =>
          ch.print_help(env.out)
          return
        | let se: SyntaxError =>
          env.err.print(se.string())
          env.exitcode(1)
          return
        end

      let owner = cmd.option("owner").string()
      let repo = cmd.option("repo").string()
      let issue = cmd.option("issue").i64()
      let comment = cmd.option("comment").string()
      let token = cmd.option("token").string()

      let auth = TCPConnectAuth(env.root)
      let creds =
        match \exhaustive\ MakeGitHubToken(token)
        | let t: GitHubToken => Credentials(auth, t)
        | let e: ct.ValidationFailure =>
          for msg in e.errors().values() do
            env.err.print(msg)
          end
          env.exitcode(1)
          return
        end

      GitHub(creds).get_repo(owner, repo)
        .flatten_next[IssueOrError](
          RetrieveIssue~apply(issue))
        .flatten_next[IssueCommentOrError](
          CreateComment~apply(comment))
        .next[None](PrintComment~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive RetrieveIssue
  """
  Retrieves an issue from a repository result.
  """
  fun apply(
    number: I64,
    r: RepositoryOrError)
    : Promise[IssueOrError]
  =>
    match \exhaustive\ r
    | let repo: Repository =>
      repo.get_issue(number)
    | let e: RequestError =>
      Promise[IssueOrError] .> apply(e)
    end

primitive CreateComment
  """
  Creates a comment on an issue result.
  """
  fun apply(
    body: String,
    i: IssueOrError)
    : Promise[IssueCommentOrError]
  =>
    match \exhaustive\ i
    | let issue: Issue =>
      issue.create_comment(body)
    | let e: RequestError =>
      Promise[IssueCommentOrError] .> apply(e)
    end

primitive PrintComment
  """
  Prints issue comment details to the given output stream.
  """
  fun apply(out: OutStream, c: IssueCommentOrError) =>
    match \exhaustive\ c
    | let comment: IssueComment =>
      out.print("Comment created")
      out.print(comment.body)
    | let e: RequestError =>
      out.print("Unable to create comment")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
