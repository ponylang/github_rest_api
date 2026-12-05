use http_client = "http_client"
use "json"

primitive _StatusFailure
  """
  The failure for a response whose status the operation does not treat as
  success: `RateLimited` when GitHub rate limited the request, otherwise
  `UnexpectedStatus`.

  A 403 or 429 is a rate limit when it has a `retry-after` header or when the
  `message` field of its JSON body contains "rate limit", which GitHub's
  primary and secondary rate limit responses both do. A 403 or 429 without
  either signal does not match a known rate limit response, so it is an
  `UnexpectedStatus`.
  `x-ratelimit-remaining: 0` alone does not make a 403 a rate limit.
  Permission 403s count against the same window and report what is left in
  it, so the last request of a window carries `remaining: 0` whether it
  succeeds, is refused for missing permissions, or anything else. A
  permission 403 arriving exactly as the window ran out was not observed; the
  rule follows from the counter behavior GitHub showed on permission 403s.
  If GitHub changes its message text, a rate limit without `retry-after`
  falls back to `UnexpectedStatus`, so the caller never retries a request
  that cannot succeed.
  """
  fun apply(response: http_client.HTTPResponse val, arrived: I64)
    : (RateLimited | UnexpectedStatus)
  =>
    """
    `arrived` is when the response arrived, in UTC epoch seconds; a
    `retry-after` delay counts from it.
    """
    let status = response.status
    let body: String val = String.from_array(response.body)
    let retry_after_header = response.headers.get("retry-after")
    let is_rate_limit =
      ((status == 403) or (status == 429)) and
        ((retry_after_header isnt None) or _MessageSaysRateLimit(response))
    if not is_rate_limit then
      return UnexpectedStatus(status, body)
    end
    let delay =
      match retry_after_header
      | let v: String => _ParseDigits.u64(v)
      else None
      end
    let remaining =
      match response.headers.get("x-ratelimit-remaining")
      | let v: String => _ParseDigits.u64(v)
      else None
      end
    let window_used_up =
      match remaining
      | let n: U64 => n == 0
      else false
      end
    let retry_at: (I64 | None) =
      match delay
      | let d: U64 =>
        let room = (I64.max_value() - arrived.max(0)).u64()
        if d > room then I64.max_value() else arrived.max(0) + d.i64() end
      else
        if window_used_up then
          match response.headers.get("x-ratelimit-reset")
          | let v: String => _ParseDigits.i64(v)
          else None
          end
        else
          None
        end
      end
    RateLimited(status, body, retry_at)

primitive _MessageSaysRateLimit
  fun apply(response: http_client.HTTPResponse val): Bool =>
    match http_client.ResponseJSON(response)
    | let json: JSONValue =>
      try
        JSONNav(json)("message").as_string()?.lower().contains("rate limit")
      else
        false
      end
    else
      false
    end

primitive _ParseDigits
  """
  Parses a header value made only of ASCII digits, as GitHub sends for
  `retry-after` and `x-ratelimit-reset`. Anything else, including an empty
  value, a sign, a base prefix, an underscore, or a value that overflows,
  gives `None`.
  """
  fun u64(value: String): (U64 | None) =>
    if (value.size() == 0) or (value.size() > 20) then return None end
    var result: U64 = 0
    for c in value.values() do
      if (c < '0') or (c > '9') then return None end
      let digit = (c - '0').u64()
      if result > ((U64.max_value() - digit) / 10) then return None end
      result = (result * 10) + digit
    end
    result

  fun i64(value: String): (I64 | None) =>
    match u64(value)
    | let v: U64 if v <= I64.max_value().u64() => v.i64()
    else None
    end
