use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GetPullRequest("ponylang", "ponyc", 5787, creds)
      .next[None]({(result: PullRequestOrError) =>
        match \exhaustive\ result
        | let item: PullRequest =>
          item.get_requested_reviewers()
            .next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints the outstanding user logins and team slugs.
  """
  fun apply(env: Env, result: RequestedReviewersOrError) =>
    match \exhaustive\ result
    | let r: RequestedReviewers =>
      env.out.print("Users: " + r.users.size().string())
      for user in r.users.values() do env.out.print(user.login) end
      env.out.print("Teams: " + r.teams.size().string())
      for team in r.teams.values() do env.out.print(team.slug) end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
