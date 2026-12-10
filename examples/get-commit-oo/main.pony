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
          "get-commit-oo",
          "Get a commit",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository")?
            OptionSpec.string(
              "repo",
              "Name of the repository")?
            OptionSpec.string(
              "sha",
              "Sha of the commit to retrieve")?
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
      let sha = cmd.option("sha").string()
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
        .flatten_next[CommitOrError](
          RetrieveCommit~apply(sha))
        .next[None](PrintCommit~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive RetrieveCommit
  """
  Retrieves a commit from a repository result.
  """
  fun apply(
    sha: String,
    r: RepositoryOrError)
    : Promise[CommitOrError]
  =>
    match \exhaustive\ r
    | let repo: Repository =>
      repo.get_commit(sha)
    | let e: RequestError =>
      Promise[CommitOrError] .> apply(e)
    end

primitive PrintCommit
  """
  Prints commit details to the given output stream.
  """
  fun apply(out: OutStream, c: CommitOrError) =>
    match \exhaustive\ c
    | let commit: Commit =>
      out.print(commit.sha)
      out.print("Git commit ==>")
      out.print(commit.git_commit.message)
      out.print(
        "author: " + commit.git_commit.author.name)
      out.print("committer: " +
        commit.git_commit.committer.name)
      out.print("Files ==>")
      PrintCommitFiles(out, commit.files)
    | let e: RequestError =>
      out.print("Unable to retrieve commit")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end

primitive PrintCommitFiles
  """
  Prints a page of a commit's changed files, then fetches and prints the next
  page until there are no more.
  """
  fun apply(out: OutStream, r: (PaginatedList[CommitFile] | RequestError)) =>
    match \exhaustive\ r
    | let files: PaginatedList[CommitFile] =>
      for f in files.results.values() do
        out.print("--------")
        out.print(f.filename)
        out.print(f.sha)
        out.print(f.status)
      end
      match files.next_page()
      | let promise: Promise[(PaginatedList[CommitFile] | RequestError)] =>
        promise.next[None](PrintCommitFiles~apply(out))
      else
        out.print("------- No more files")
      end
    | let e: RequestError =>
      out.print("Unable to retrieve the next page of files")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
