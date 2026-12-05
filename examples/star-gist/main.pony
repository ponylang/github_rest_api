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
          "star-gist",
          "Star a gist then check if it is starred",
          [
            OptionSpec.string(
              "gist-id",
              "ID of the gist to star")?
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

      let gist_id = cmd.option("gist-id").string()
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

      StarGist(gist_id, creds)
        .flatten_next[BoolOrError](
          CheckStar~apply(gist_id, creds))
        .next[None](PrintResult~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive CheckStar
  """
  Checks whether a gist is starred after starring it.
  """
  fun apply(
    gist_id: String,
    creds: Credentials,
    d: DeletedOrError): Promise[BoolOrError]
  =>
    match \exhaustive\ d
    | Deleted =>
      CheckGistStar(gist_id, creds)
    | let e: RequestError =>
      Promise[BoolOrError] .> apply(e)
    end

primitive PrintResult
  """
  Prints whether a gist is starred.
  """
  fun apply(out: OutStream, r: BoolOrError) =>
    match \exhaustive\ r
    | let starred: Bool =>
      out.print(
        "Is starred: " + starred.string())
    | let e: RequestError =>
      out.print("Error")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
