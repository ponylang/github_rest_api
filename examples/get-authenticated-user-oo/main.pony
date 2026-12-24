use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use ct = "constrained_types"

actor Main
  new create(env: Env) =>
    for v in env.vars.values() do
      if v.at("GITHUB_TOKEN=", 0) then
        match \exhaustive\ MakeGitHubToken(v.substring(13))
        | let token: GitHubToken =>
          lookup(env, Credentials(TCPConnectAuth(env.root), token))
        | let failure: ct.ValidationFailure =>
          for msg in failure.errors().values() do env.err.print(msg) end
          env.exitcode(1)
        end
        return
      end
    end
    env.err.print("Set GITHUB_TOKEN to a personal access token.")
    env.exitcode(1)

  fun lookup(env: Env, creds: Credentials) =>
    GitHub(creds).get_authenticated_user().next[None]({(result: UserOrError) =>
      match \exhaustive\ result
      | let user: User =>
        env.out.print(user.login + " (" + user.id.string() + ")")
        env.out.print(user.html_url)
      | let e: RequestError =>
        env.err.print(e.message())
        env.exitcode(1)
      end
    })
