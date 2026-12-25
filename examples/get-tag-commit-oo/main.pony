use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetRepositoryTags("ponylang", "github_rest_api", creds)
      .next[None]({(result: (PaginatedList[Tag] | RequestError)) =>
        match \exhaustive\ result
        | let page: PaginatedList[Tag] =>
          try
            let tag' = page.results(0)?
            tag'.get_commit().next[None](PrintTagCommit~apply(env, tag'.name))
          else
            env.err.print("Repository has no tags")
            env.exitcode(1)
          end
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintTagCommit
  """
  Prints the tag name, commit SHA, and author name.
  """
  fun apply(env: Env, tag_name: String, result: CommitOrError) =>
    match \exhaustive\ result
    | let commit: Commit =>
      env.out.print(
        tag_name + ": " + commit.sha + " (" +
          commit.git_commit.author.name + ")")
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
