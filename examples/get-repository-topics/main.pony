use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    try
      let size = MakePerPage(2) as PerPage
      GetRepositoryTopics("ponylang", "ponyc", creds, size)
        .next[None](PrintTopics~apply(env))
    else
      env.err.print("Invalid page size.")
      env.exitcode(1)
    end

primitive PrintTopics
  """
  Print one topic per line and fetch the next page if available.
  """
  fun apply(env: Env, result: (PaginatedList[String] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[String] =>
      for topic in page.results.values() do env.out.print(topic) end
      match page.next_page()
      | let p: Promise[(PaginatedList[String] | RequestError)] =>
        p.next[None](PrintTopics~apply(env))
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
