## Report GitHub rate limits as RateLimited

When GitHub rate limits a request, the request now fails with `RateLimited` instead of a plain 403 or 429 status. Before, telling a rate limit from a permission failure meant looking for "rate limit" in the response body, and the response headers that say when to retry were not available.

`RateLimited` has `status`, `response_body`, and `retry_at`. `retry_at` is when GitHub says you can retry, in UTC epoch seconds. When GitHub sends `retry-after` as a number of seconds, the library adds those seconds to the time the response arrived. Otherwise, when no requests are left in the current window, `retry_at` is GitHub's `x-ratelimit-reset` time. When GitHub gives no time, `retry_at` is `None`, and GitHub asks clients to wait at least a minute. `message()` includes the time, for example `Rate limited by GitHub; retry at 2026-12-05 01:00:00 UTC`.

```pony
use "time"

match result
| let e: RateLimited =>
  match e.retry_at
  | let epoch: I64 => retry_in((epoch - Time.seconds()).max(0))
  | None => retry_in(60)
  end
| let e: RequestError => env.out.print(e.message())
end
```

A reset time comes from GitHub's clock and can already be in the past, so clamp the wait at zero as above.

A 403 or 429 is reported as `RateLimited` when it has a `retry-after` header or when GitHub's error message says "rate limit"; any other 403 or 429 is still `UnexpectedStatus`.
