use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetGitReference("ponylang", "github_rest_api", "tags/0.16.0", creds)
      .next[None](ReadTag~apply(env, creds))

primitive ReadTag
  """
  Fetch the tag object if the reference points to one.
  """
  fun apply(env: Env, creds: Credentials, result: GitReferenceOrError) =>
    match \exhaustive\ result
    | let item: GitReference =>
      if item.object_type == "tag" then
        GetGitTag("ponylang", "github_rest_api", item.object_sha, creds)
          .next[None](PrintResult~apply(env))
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
