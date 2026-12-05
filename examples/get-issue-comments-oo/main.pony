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
          "get-issue-comments-oo",
          "Get all comments for an issue",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository the issue is in")?
            OptionSpec.string(
              "repo",
              "Name of the repository the issue is in")?
            OptionSpec.i64(
              "issue",
              "Issue number to get comments for")?
            OptionSpec.string(
              "token",
              "GitHub personal access token"
              where default' = "")?
          ]
        )? .> add_help()?

      let cmd =
        match \exhaustive\ CommandParser(cs).parse(
          env.args,
          env.vars)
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
      let token = cmd.option("token").string()

      let auth = TCPConnectAuth(env.root)
      let creds =
        if token == "" then
          Credentials(auth)
        else
          match \exhaustive\ MakeGitHubToken(token)
          | let t: GitHubToken => Credentials(auth, t)
          | let e: ct.ValidationFailure =>
            for msg in e.errors().values() do
              env.err.print(msg)
            end
            env.exitcode(1)
            return
          end
        end

      GitHub(creds).get_repo(owner, repo)
        .flatten_next[IssueOrError](
          RetrieveIssue~apply(issue))
        .flatten_next[(PaginatedList[IssueComment] | RequestError)](
          RetrieveComments~apply())
        .next[None](
          PrintIssueComments~apply(env.out))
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

primitive RetrieveComments
  """
  Retrieves comments from an issue result.
  """
  fun apply(
    i: IssueOrError)
    : Promise[(PaginatedList[IssueComment] | RequestError)]
  =>
    match \exhaustive\ i
    | let issue: Issue =>
      issue.get_comments()
    | let e: RequestError =>
      Promise[(PaginatedList[IssueComment] | RequestError)] .> apply(e)
    end

primitive PrintIssueComments
  """
  Prints issue comments to the given output stream.
  """
  fun apply(
    out: OutStream,
    r: (PaginatedList[IssueComment] | RequestError))
  =>
    match \exhaustive\ r
    | let list: PaginatedList[IssueComment] =>
      for c in list.results.values() do
        out.print("Comment ==>")
        out.print(c.body)
        out.print(c.html_url)
        out.print(c.issue_url)
      end
      match list.next_page()
      | let promise: Promise[(PaginatedList[IssueComment] | RequestError)] =>
        promise.next[None](PrintIssueComments~apply(out))
      else
        out.print("------- No more comments")
      end
    | let e: RequestError =>
      out.print("Unable to retrieve issue comments")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
