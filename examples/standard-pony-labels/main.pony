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
          "standard-pony-labels",
          "Deletes all labels and creates standard ones",
          [
            OptionSpec.string(
              "owner",
              "Owner of the repository")?
            OptionSpec.string(
              "repo",
              "Name of the repository")?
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

      let p = GetRepositoryLabels(owner, repo, creds)
        .next[None](
          CollectLabelNames~apply(
            env.out, owner, repo, creds, recover val Array[String] end))
    else
      env.out.print("Something went wrong")
    end

primitive CollectLabelNames
  """
  Collects the names of every label in a repository, one page at a time.
  `names` holds the names from the pages already read; pass an empty array for
  the first page. After the last page, hands the names to `DeleteLabels`. If a
  page fails to load, prints the error and deletes nothing.
  """
  fun apply(
    out: OutStream,
    owner: String,
    repo: String,
    creds: Credentials,
    names: Array[String] val,
    l: (PaginatedList[Label] | RequestError))
  =>
    match \exhaustive\ l
    | let pl: PaginatedList[Label] =>
      let all_names: Array[String] val =
        recover val
          let a = Array[String](names.size() + pl.results.size())
          a.append(names)
          for label in pl.results.values() do
            a.push(label.name)
          end
          a
        end
      match \exhaustive\ pl.next_page()
      | let next: Promise[(PaginatedList[Label] | RequestError)] =>
        next.next[None](
          CollectLabelNames~apply(out, owner, repo, creds, all_names))
      | None =>
        DeleteLabels(out, owner, repo, creds, all_names)
      end
    | let e: RequestError =>
      out.print("Unable to retrieve repository labels")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end

primitive DeleteLabels
  """
  Deletes every named label, then creates the standard ponylang labels once
  all the deletes have finished, whether or not they succeeded.
  """
  fun apply(
    out: OutStream,
    owner: String,
    repo: String,
    creds: Credentials,
    names: Array[String] val)
  =>
    let deletes = Array[Promise[DeletedOrError]](names.size())
    for name in names.values() do
      out.print("Deleting " + name + " label")
      deletes.push(
        DeleteLabel(owner, repo, name, creds)
          .next[DeletedOrError](NotifyLabelDeleted~apply(out, name)))
    end
    Promises[DeletedOrError].join(deletes.values())
      .next[None](
        {(_: Array[DeletedOrError] val)(out, owner, repo, creds) =>
          CreatePonyLabels(out, owner, repo, creds)
        })

primitive NotifyLabelDeleted
  """
  Prints the result of deleting a label and returns it.
  """
  fun apply(
    out: OutStream,
    label: String,
    d: DeletedOrError)
    : DeletedOrError
  =>
    match \exhaustive\ d
    | Deleted =>
      out.print("Label " + label + " has been deleted")
    | let e: RequestError =>
      out.print("Unable to delete " + label + " label")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
    d

primitive CreatePonyLabels
  """
  Creates the standard ponylang labels in a
  repository.
  """
  fun apply(
    out: OutStream,
    owner: String,
    repo: String,
    creds: Credentials)
  =>
    let standard_pony_labels:
      Array[(String, String, String)] val =
        [
          ("bug", "f7c6c7",
            "Something isn't working")
          ("changelog - added", "ffaa55",
            "Automatically add \"Added\" entry")
          ("changelog - changed", "ff7755",
            "Automatically add \"Changed\" entry")
          ("changelog - fixed", "77aa55",
            "Automatically add \"Fixed\" entry")
          ("do not merge", "d93f0b",
            "This PR should not be merged")
          ("documentation", "0075ca",
            "Improvements or additions to docs")
          ("enhancement", "a2eeef",
            "New feature or request")
          ("good first issue", "7057ff",
            "Good for newcomers")
          ("help wanted", "008672",
            "Extra attention is needed")
          ("needs discussion", "ffffdd",
            "Needs to be discussed further")
          ("needs investigation", "D3D3D3",
            "Needs investigation before work")
          ("triggers release", "006b75",
            "Results in an emergency release")
          ("discuss during sync", "CC1F71",
            "Discuss during an upcoming sync")
        ]

    for label in standard_pony_labels.values() do
      CreateLabel(
        owner,
        repo,
        label._1,
        creds,
        label._2,
        label._3)
        .next[None](
          NotifyLabelCreated~apply(
            out, label._1))
    end

primitive NotifyLabelCreated
  """
  Handles the result of creating a label.
  """
  fun apply(
    out: OutStream,
    label: String,
    l: LabelOrError)
  =>
    match \exhaustive\ l
    | let l': Label =>
      out.print(
        "Label " + label + " created")
    | let e: RequestError =>
      out.print(
        "Unable to create " + label + " label")
      out.print(e.message())
      match e
      | let s: (UnexpectedStatus | RateLimited) =>
        out.print(s.response_body())
      end
    end
