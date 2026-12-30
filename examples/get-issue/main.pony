use "../../github_rest_api"
use "../../github_rest_api/request"
use "cli"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      let cs =
        CommandSpec.leaf(
          "get-issue",
          "Get an issue",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository the issue is in")?
            OptionSpec.string(
              "repo",
              "Name of the repository the issue is in")?
            OptionSpec.i64(
              "issue",
              "Issue number to retrieve")?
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

      let p = GetIssue(owner, repo, issue, creds)
      p.next[None](PrintIssue~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive PrintIssue
  """
  Prints details of a fetched issue to the given output stream.
  """
  fun apply(out: OutStream, i: IssueOrError) =>
    match \exhaustive\ i
    | let issue: Issue =>
      out.print("Number: " + issue.number.string())
      out.print("ID: " + issue.id.string())
      out.print(issue.title)
      try
        out.print(issue.body as String)
      end
      out.print("Labels ==>")
      for l in issue.labels.values() do
        out.print(l.name)
      end
    | let e: RequestError =>
      out.print("Unable to retrieve issue")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
