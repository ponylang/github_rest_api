use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_git_reference("tags/0.16.0")
            .next[None](ReadTag~apply(env, repo))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive ReadTag
  """
  Fetch the tag object if the reference points to one.
  """
  fun apply(env: Env, repo: Repository, result: GitReferenceOrError) =>
    match \exhaustive\ result
    | let item: GitReference =>
      if item.object_type == "tag" then
        repo.get_git_tag(item.object_sha).next[None](PrintResult~apply(env))
      else
        env.err.print("The reference points to a " + item.object_type)
        env.exitcode(1)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end

primitive PrintResult
  """
  Print the tag name, tag SHA and immediate target.
  """
  fun apply(env: Env, result: GitTagOrError) =>
    match \exhaustive\ result
    | let tag': GitTag =>
      env.out.print(
        tag'.name + " " + tag'.sha + " " + tag'.object_type + " " +
          tag'.object_sha)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
