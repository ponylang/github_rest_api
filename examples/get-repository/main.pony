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
          "get-repository",
          "Get information about a repository",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository")?
            OptionSpec.string(
              "repo",
              "Name of the repository")?
            OptionSpec.string(
              "token",
              "GitHub personal access token"
              where default' = "")?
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

      let p = GetRepository(owner, repo, creds)
      p.next[None](PrintRepository~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive PrintRepository
  """
  Prints repository details to the given output stream.
  """
  fun apply(out: OutStream, c: RepositoryOrError) =>
    match \exhaustive\ c
    | let repo: Repository =>
      out.print("Repository")
      out.print(repo.name)
      out.print(repo.full_name)
      match repo.description
      | let d: String => out.print(d)
      end
      out.print(repo.html_url)
    | let e: ConnectionFailed if e.reason() is ConnectionFailedTimeout =>
      out.print("The connection timed out. Retrying is safe.")
    | RequestTimedOut =>
      out.print("GitHub took too long. Retrying is safe for a GET.")
    | let e: UnexpectedStatus if e.status() == 404 =>
      out.print("No such repository, or no access to it.")
    | let e: RateLimited =>
      out.print(e.message())
    | let e: UnexpectedStatus =>
      out.print("Unable to retrieve repository: " + e.message())
      out.print(e.response_body())
    | let e: RequestError =>
      out.print("Unable to retrieve repository: " + e.message())
    end
