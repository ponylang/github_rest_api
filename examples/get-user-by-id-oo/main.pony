use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_user_by_id(583231).next[None]({(result: UserOrError) =>
      match \exhaustive\ result
      | let user: User =>
        env.out.print(user.login + " (" + user.id.string() + ")")
        env.out.print(user.html_url)
      | let e: RequestError =>
        env.err.print(e.message())
        env.exitcode(1)
      end
    })
