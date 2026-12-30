use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("ponylang", "github_rest_api")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_languages().next[None](PrintLanguages~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintLanguages
  """
  Print each language name and its byte count.
  """
  fun apply(env: Env, result: RepositoryLanguagesOrError) =>
    match \exhaustive\ result
    | let languages: Array[(String, I64)] val =>
      for (name, bytes) in languages.values() do
        env.out.print(name + " " + bytes.string())
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
