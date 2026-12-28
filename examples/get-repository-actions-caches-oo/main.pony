use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    GitHub(creds).get_repo("actions", "cache")
      .next[None]({(result: RepositoryOrError) =>
        match \exhaustive\ result
        | let repo: Repository =>
          repo.get_actions_caches(where sort = SortBySizeInBytes)
            .next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Print each cache ID, size in bytes and last access time.
  """
  fun apply(env: Env, result: (PaginatedList[ActionsCache] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[ActionsCache] =>
      if page.results.size() == 0 then env.out.print("No caches.") end
      for cache in page.results.values() do
        env.out.print(
          cache.id.string() + " " + cache.size_in_bytes.string() + " " +
            cache.last_accessed_at)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
