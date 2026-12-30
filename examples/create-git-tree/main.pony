use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"

actor Main
  new create(env: Env) =>
    try
      if (env.args.size() != 4) or (env.args(3)? != "create") then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      let changes: Array[GitTreeChange] val =
        [ GitTreeContent("hello.txt", "Hello, Pony!")
          GitTreeContent("docs/index.md", "# Welcome") ]
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            CreateGitTree(owner, repo, changes, creds)
              .next[None](PrintResult~apply(env))
          | let failure: ct.ValidationFailure =>
            for msg in failure.errors().values() do env.err.print(msg) end
            env.exitcode(1)
          end
          return
        end
      end
      env.err.print("Set GITHUB_TOKEN to a personal access token.")
      env.exitcode(1)
    else
      env.err.print("Usage: create-git-tree OWNER REPO create")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Print the SHA of the tree.
  """
  fun apply(env: Env, result: GitTreeOrError) =>
    match \exhaustive\ result
    | let item: GitTree =>
      env.out.print(item.sha)
    | let e: RequestError =>
      env.err.print(e.message())
      env.err.print("GitHub may have created the tree.")
      env.exitcode(1)
    end
