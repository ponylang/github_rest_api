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
          "get-pull-request-files-oo",
          "List changed files in a pull request",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository")?
            OptionSpec.string(
              "repo",
              "Name of the repository")?
            OptionSpec.i64(
              "pr",
              "Pull request number to get files for")?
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
        .flatten_next[(PaginatedList[PullRequestFile] | RequestError)](
          RetrievePullRequestFiles~apply())
        .next[None](
          PrintPullRequestFiles~apply(env.out))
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

primitive RetrievePullRequestFiles
  """
  Retrieves files from a pull request result.
  """
  fun apply(
    p: PullRequestOrError)
    : Promise[(PaginatedList[PullRequestFile] | RequestError)]
  =>
    match \exhaustive\ p
    | let pr: PullRequest =>
      pr.get_files()
    | let e: RequestError =>
      Promise[(PaginatedList[PullRequestFile] | RequestError)] .> apply(e)
    end

primitive PrintPullRequestFiles
  """
  Prints the status and name of each file GitHub returns.
  """
  fun apply(
    out: OutStream,
    r: (PaginatedList[PullRequestFile] | RequestError))
  =>
    match \exhaustive\ r
    | let list: PaginatedList[PullRequestFile] =>
      for f in list.results.values() do
        out.print(f.status + " " + f.filename)
      end
      match list.next_page()
      | let promise: Promise[(PaginatedList[PullRequestFile] | RequestError)] =>
        promise.next[None](PrintPullRequestFiles~apply(out))
      else
        out.print("------- No more files")
      end
    | let e: RequestError =>
      out.print(
        "Unable to retrieve pull request files")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
