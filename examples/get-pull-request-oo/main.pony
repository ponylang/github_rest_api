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
          "get-pull-request-oo",
          "Get pull request",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository")?
            OptionSpec.string(
              "repo",
              "Name of the repository")?
            OptionSpec.i64(
              "pr",
              "Pull request number to retrieve")?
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
      let pr = cmd.option("pr").i64()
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
        .flatten_next[PullRequestOrError](
          RetrievePullRequest~apply(pr))
        .next[None](
          PrintPullRequest~apply(env.out))

      let p = GetPullRequest(owner, repo, pr, creds)
      p.next[None](
        PrintPullRequest~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive RetrievePullRequest
  """
  Retrieves a pull request from a repository result.
  """
  fun apply(
    number: I64,
    r: RepositoryOrError)
    : Promise[PullRequestOrError]
  =>
    match \exhaustive\ r
    | let repo: Repository =>
      repo.get_pull_request(number)
    | let e: RequestError =>
      Promise[PullRequestOrError] .> apply(e)
    end

primitive PrintPullRequest
  """
  Prints details of a pull request to the given output stream.
  """
  fun apply(out: OutStream, p: PullRequestOrError) =>
    match \exhaustive\ p
    | let pr: PullRequest =>
      out.print(pr.number.string())
      out.print(pr.title)
      try out.print(pr.body as String) end
      out.print("Labels ==>")
      for l in pr.labels.values() do
        out.print(l.name)
      end
    | let e: RequestError =>
      out.print("Unable to retrieve pull request")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
