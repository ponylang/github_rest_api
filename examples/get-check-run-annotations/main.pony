use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let id =
      try
        if env.args.size() != 2 then error end
        let n = env.args(1)?.i64()?
        if (n <= 0) or (n.string() != env.args(1)?) then error end
        n
      else
        env.err.print("Usage: get-check-run-annotations CHECK_RUN_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GetCheckRunAnnotations("ponylang", "github_rest_api", id, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Print the path, start line and message for each annotation on the page.
  """
  fun apply(
    env: Env,
    result: (PaginatedList[CheckRunAnnotation] | RequestError))
  =>
    match \exhaustive\ result
    | let page: PaginatedList[CheckRunAnnotation] =>
      if page.results.size() == 0 then env.out.print("No annotations") end
      for item in page.results.values() do
        let message = try item.message as String else "no message" end
        env.out.print(
          item.path + ":" + item.start_line.string() + " " + message)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
