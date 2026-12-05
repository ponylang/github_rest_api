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
          "get-issues-oo",
          "List issues in a repository",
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
            OptionSpec.string(
              "labels",
              "Comma-separated label names to filter by"
              where default' = "")?
            OptionSpec.string(
              "state",
              "Issue state: open, closed, or all"
              where default' = "open")?
            OptionSpec.string(
              "sort",
              "Sort field: created, updated, or comments"
              where default' = "created")?
            OptionSpec.string(
              "direction",
              "Sort direction: asc or desc"
              where default' = "desc")?
            OptionSpec.string(
              "since",
              "Only issues updated at or after " +
                "this ISO 8601 timestamp"
              where default' = "")?
            OptionSpec.u64(
              "per-page",
              "Results per page (1-100; 0 uses default 30)"
              where default' = 0)?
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
      let token = cmd.option("token").string()
      let labels = cmd.option("labels").string()
      let state_str = cmd.option("state").string()
      let sort_str = cmd.option("sort").string()
      let direction_str =
        cmd.option("direction").string()
      let since = cmd.option("since").string()
      let per_page_u = cmd.option("per-page").u64()

      let state: IssueState =
        match state_str
        | "open" => StateOpen
        | "closed" => StateClosed
        | "all" => StateAll
        else
          env.err.print("Invalid --state: must be open, closed, or all")
          env.exitcode(1)
          return
        end

      let sort: IssueSort =
        match sort_str
        | "created" => SortByCreated
        | "updated" => SortByUpdated
        | "comments" => SortByComments
        else
          env.err.print("Invalid --sort: must be created, updated, or comments")
          env.exitcode(1)
          return
        end

      let direction: SortDirection =
        match direction_str
        | "asc" => SortAscending
        | "desc" => SortDescending
        else
          env.err.print("Invalid --direction: must be asc or desc")
          env.exitcode(1)
          return
        end

      let per_page: (PerPage | None) =
        if per_page_u == 0 then
          None
        else
          match \exhaustive\ MakePerPage(per_page_u)
          | let pp: PerPage => pp
          | let e: ct.ValidationFailure =>
            for msg in e.errors().values() do
              env.err.print(msg)
            end
            env.exitcode(1)
            return
          end
        end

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
        .flatten_next[
          (PaginatedList[Issue] | RequestError)](
          RetrieveIssues~apply(
            labels,
            state,
            sort,
            direction,
            since,
            per_page))
        .next[None](PrintIssues~apply(env.out))
    else
      env.out.print("Something went wrong")
    end

primitive RetrieveIssues
  """
  Retrieves issues from a repository result.
  """
  fun apply(
    labels: String,
    state: IssueState,
    sort: IssueSort,
    direction: SortDirection,
    since: String,
    per_page: (PerPage | None),
    r: RepositoryOrError)
    : Promise[(PaginatedList[Issue] | RequestError)]
  =>
    match \exhaustive\ r
    | let repo: Repository =>
      repo.get_issues(
        labels,
        state,
        sort,
        direction,
        since,
        per_page)
    | let e: RequestError =>
      Promise[
        (PaginatedList[Issue] | RequestError)]
        .> apply(e)
    end

primitive PrintIssues
  """
  Prints a paginated list of issues to the given output stream.
  """
  fun apply(
    out: OutStream,
    r: (PaginatedList[Issue] | RequestError))
  =>
    match \exhaustive\ r
    | let list: PaginatedList[Issue] =>
      for issue in list.results.values() do
        let state =
          match issue.state
          | let s: String => s
          else "unknown"
          end
        out.print(
          "#" + issue.number.string() +
            " [" + state + "] " +
            issue.title)
        if issue.labels.size() > 0 then
          let label_names = recover trn String end
          for (i, label) in issue.labels.pairs() do
            if i > 0 then
              label_names.append(", ")
            end
            label_names.append(label.name)
          end
          out.print(
            "  Labels: " + consume label_names)
        end
      end
      match list.next_page()
      | let promise: Promise[
        (PaginatedList[Issue] | RequestError)]
      =>
        promise.next[None](
          PrintIssues~apply(out))
      else
        out.print("------- No more issues")
      end
    | let e: RequestError =>
      out.print("Unable to list issues")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
