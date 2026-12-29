use "../../github_rest_api"
use "../../github_rest_api/request"
use ct = "constrained_types"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    try
      if env.args.size() != 3 then error end
      let owner = env.args(1)?
      let repo = env.args(2)?
      for part in [owner; repo].values() do
        if (part == "") or (part == ".") or (part == "..") then error end
        if part.contains("/") then error end
      end
      for v in env.vars.values() do
        if v.at("GITHUB_TOKEN=", 0) then
          match \exhaustive\ MakeGitHubToken(v.substring(13))
          | let token: GitHubToken =>
            let creds = Credentials(TCPConnectAuth(env.root), token)
            GetRepositoryCollaborators(owner, repo, creds)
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
      env.err.print("Usage: get-repository-collaborators OWNER REPO")
      env.exitcode(1)
    end

primitive PrintResult
  """
  Print each login and role and follow the next link if present.
  """
  fun apply(env: Env, result: (PaginatedList[Collaborator] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[Collaborator] =>
      for entry in page.results.values() do
        env.out.print(entry.user.login + " " + entry.role_name)
      end
      match page.next_page()
      | let p: Promise[(PaginatedList[Collaborator] | RequestError)] =>
        p.next[None](PrintResult~apply(env))
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
