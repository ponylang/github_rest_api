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
    GitHub(creds).get_org_issue_fields("ponylang")
      .next[None](
        {(result: OrganizationIssueFieldsOrError) =>
          match \exhaustive\ result
          | let fields: Array[OrganizationIssueField] val =>
            for field in fields.values() do
              env.out.print(field.id.string() + " " + field.name)
              match field.options
              | let choices: Array[OrganizationIssueFieldOption] val =>
                for choice in choices.values() do
                  env.out.print("  " + choice.name)
                end
              end
            end
          | let e: RequestError =>
            env.err.print(e.message())
            env.exitcode(1)
          end
        })
