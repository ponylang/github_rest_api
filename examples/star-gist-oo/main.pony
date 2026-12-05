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
          "star-gist-oo",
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

      GitHub(creds).get_gist(gist_id)
        .flatten_next[DeletedOrError](
          StarIt~apply())
        .flatten_next[BoolOrError](
          CheckIt~apply())
        .next[None](PrintResult~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive StarIt
  """
  Stars a gist from the API result.
  """
  fun apply(g: GistOrError): Promise[DeletedOrError] =>
    match \exhaustive\ g
    | let gist: Gist =>
      gist.star()
    | let e: RequestError =>
      Promise[DeletedOrError] .> apply(e)
    end

primitive CheckIt
  """
  Checks star status after starring.
  """
  fun apply(
    d: DeletedOrError): Promise[BoolOrError]
  =>
    match \exhaustive\ d
    | Deleted =>
      Promise[BoolOrError] .> apply(true)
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
