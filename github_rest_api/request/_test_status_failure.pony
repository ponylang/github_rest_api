use http_client = "http_client"
use "pony_test"

primitive \nodoc\ _TestResponse
  fun apply(
    status: U16,
    headers: Array[(String, String)] val,
    body: String)
    : http_client.HTTPResponse val
  =>
    let h =
      recover val
        let h' = http_client.Headers
        for (n, v) in headers.values() do h'.add(n, v) end
        h'
      end
    http_client.HTTPResponse(http_client.HTTP11, status, "", h, body.array())

primitive \nodoc\ _TestClassify
  """
  Classifies `response` as if it arrived at 1000 seconds after the epoch.
  """
  fun apply(response: http_client.HTTPResponse val)
    : (RateLimited | UnexpectedStatus)
  =>
    _StatusFailure(response, 1000)

primitive \nodoc\ _TestExpectRateLimited
  fun apply(
    h: TestHelper,
    result: (RateLimited | UnexpectedStatus),
    retry_at: (I64 | None))
  =>
    match \exhaustive\ result
    | let r: RateLimited =>
      _TestOptionalI64(h, retry_at, r.retry_at(), "retry_at")
    | let u: UnexpectedStatus =>
      h.fail(
        "expected RateLimited, got UnexpectedStatus " + u.status().string())
    end

primitive \nodoc\ _TestExpectUnexpectedStatus
  fun apply(h: TestHelper, result: (RateLimited | UnexpectedStatus)) =>
    match \exhaustive\ result
    | let r: RateLimited => h.fail("expected UnexpectedStatus: " + r.message())
    | let _: UnexpectedStatus => None
    end

class \nodoc\ _TestStatusFailureRateLimits is UnitTest
  """
  Responses GitHub sends for a rate limit give `RateLimited` with the retry
  time from the headers. The response arrives at 1000.
  """
  fun name(): String => "request/status-failure/rate-limits"

  fun ref apply(h: TestHelper) =>
    let primary = """{"message":"API rate limit exceeded for 192.0.2.1."}"""
    let secondary =
      """{"message":"You have exceeded a secondary rate limit."}"""

    // Primary limit, as GitHub sends it.
    let primary_limit =
      _TestClassify(
        _TestResponse(
          403,
          [("x-ratelimit-remaining", "0"); ("x-ratelimit-reset", "1796447543")],
          primary))
    _TestExpectRateLimited(h, primary_limit, 1796447543)

    // Secondary limit with retry-after.
    let with_retry_after =
      _TestClassify(_TestResponse(403, [("retry-after", "60")], "{}"))
    _TestExpectRateLimited(h, with_retry_after, 1060)

    // Secondary limit with only the message.
    let message_only =
      _TestClassify(
        _TestResponse(403, [("x-ratelimit-remaining", "12")], secondary))
    _TestExpectRateLimited(h, message_only, None)

    // 429 with the message.
    let message_429 =
      _TestClassify(
        _TestResponse(429, [], """{"message":"API rate limit exceeded"}"""))
    _TestExpectRateLimited(h, message_429, None)

    // retry-after wins when both are present.
    let both =
      _TestClassify(
        _TestResponse(
          429,
          [ ("retry-after", "30"); ("x-ratelimit-remaining", "0")
            ("x-ratelimit-reset", "100") ],
          ""))
    _TestExpectRateLimited(h, both, 1030)

    // The reset time only counts when no requests are left.
    let remaining_left =
      _TestClassify(
        _TestResponse(
          429,
          [("x-ratelimit-remaining", "5"); ("x-ratelimit-reset", "100")],
          primary))
    _TestExpectRateLimited(h, remaining_left, None)

    // Upper case in the message.
    let upper =
      _TestClassify(
        _TestResponse(403, [], """{"message":"API Rate Limit Exceeded"}"""))
    _TestExpectRateLimited(h, upper, None)

    // A retry-after that is not in seconds still marks a rate limit.
    let date_retry_after =
      _TestClassify(
        _TestResponse(
          403,
          [("retry-after", "Wed, 21 Oct 2015 07:28:00 GMT")],
          """{"message":"Forbidden"}"""))
    _TestExpectRateLimited(h, date_retry_after, None)

    // A retry-after that is not in seconds falls back to the reset time.
    let date_with_reset =
      _TestClassify(
        _TestResponse(
          403,
          [ ("retry-after", "Wed, 21 Oct 2015 07:28:00 GMT")
            ("x-ratelimit-remaining", "0"); ("x-ratelimit-reset", "100") ],
          """{"message":"Forbidden"}"""))
    _TestExpectRateLimited(h, date_with_reset, 100)

    // A reset that does not parse gives no reset time.
    let bad_reset =
      _TestClassify(
        _TestResponse(
          429,
          [("x-ratelimit-remaining", "0"); ("x-ratelimit-reset", "abc")],
          primary))
    _TestExpectRateLimited(h, bad_reset, None)

    // "00" is zero remaining.
    let padded_zero =
      _TestClassify(
        _TestResponse(
          429,
          [("x-ratelimit-remaining", "00"); ("x-ratelimit-reset", "100")],
          primary))
    _TestExpectRateLimited(h, padded_zero, 100)

    // A huge retry-after stops at the largest time.
    let huge =
      _TestClassify(
        _TestResponse(429, [("retry-after", "18446744073709551615")], ""))
    _TestExpectRateLimited(h, huge, I64.max_value())

    // The status and body are kept.
    match \exhaustive\ _TestClassify(_TestResponse(403, [], primary))
    | let r: RateLimited =>
      h.assert_eq[U16](403, r.status())
      h.assert_eq[String](primary, r.response_body())
    | let _: UnexpectedStatus =>
      h.fail("expected RateLimited")
    end

class \nodoc\ _TestStatusFailureOtherStatuses is UnitTest
  """
  A 403 that only has `x-ratelimit-remaining: 0`, or a message that is not
  about rate limits, is an `UnexpectedStatus`.
  """
  fun name(): String => "request/status-failure/other-statuses"

  fun ref apply(h: TestHelper) =>
    // The last request of a window can fail for a permission reason.
    let permission =
      _TestClassify(
        _TestResponse(
          403,
          [("x-ratelimit-remaining", "0"); ("x-ratelimit-reset", "100")],
          """{"message":"Must have admin rights to Repository."}"""))
    _TestExpectUnexpectedStatus(h, permission)

    let not_json = _TestClassify(_TestResponse(403, [], "rate limit"))
    _TestExpectUnexpectedStatus(h, not_json)

    // A 429 without either signal does not match a known rate limit.
    let bare_429 =
      _TestClassify(
        _TestResponse(
          429,
          [("x-ratelimit-remaining", "0"); ("x-ratelimit-reset", "100")],
          ""))
    _TestExpectUnexpectedStatus(h, bare_429)

    let no_message = _TestClassify(_TestResponse(403, [], "{}"))
    _TestExpectUnexpectedStatus(h, no_message)

    let number_message =
      _TestClassify(_TestResponse(403, [], """{"message":5}"""))
    _TestExpectUnexpectedStatus(h, number_message)

    let not_found =
      _TestClassify(
        _TestResponse(
          404,
          [("retry-after", "60")],
          """{"message":"API rate limit exceeded"}"""))
    _TestExpectUnexpectedStatus(h, not_found)

    match \exhaustive\ _TestClassify(_TestResponse(422, [], "bad"))
    | let u: UnexpectedStatus =>
      h.assert_eq[U16](422, u.status())
      h.assert_eq[String]("bad", u.response_body())
    | let r: RateLimited =>
      h.fail("expected UnexpectedStatus: " + r.message())
    end

class \nodoc\ _TestStatusFailureOnlyRateLimitStatuses is UnitTest
  """
  Only 403 and 429 can be rate limits, whatever the headers and body say.
  Checks every status.
  """
  fun name(): String => "request/status-failure/only-403-429"

  fun ref apply(h: TestHelper) =>
    let headers: Array[(String, String)] val =
      [ ("retry-after", "60"); ("x-ratelimit-remaining", "0")
        ("x-ratelimit-reset", "100") ]
    let body = """{"message":"API rate limit exceeded"}"""
    var status: U32 = 0
    while status <= U16.max_value().u32() do
      let s = status.u16()
      if (s != 403) and (s != 429) then
        match \exhaustive\ _TestClassify(_TestResponse(s, headers, body))
        | let _: RateLimited =>
          h.fail("status " + s.string() + " gave RateLimited")
        | let _: UnexpectedStatus => None
        end
      end
      status = status + 1
    end

class \nodoc\ _TestParseDigits is UnitTest
  fun name(): String => "request/status-failure/parse-digits"

  fun ref apply(h: TestHelper) =>
    _TestOptionalU64(h, 60, _ParseDigits.u64("60"), "60")
    _TestOptionalU64(h, 0, _ParseDigits.u64("0"), "0")
    _TestOptionalU64(
      h, U64.max_value(), _ParseDigits.u64("18446744073709551615"), "max")
    for bad in
      [ ""; "0x3c"; "-1"; "+1"; "6_0"; " 60"; "60s"; "1.5"
        "18446744073709551616"; "Wed, 21 Oct 2015 07:28:00 GMT" ].values()
    do
      h.assert_true(_ParseDigits.u64(bad) is None, "parsed " + bad)
    end
    _TestOptionalI64(
      h, 1796447543, _ParseDigits.i64("1796447543"), "i64")
    _TestOptionalI64(
      h, I64.max_value(), _ParseDigits.i64("9223372036854775807"), "i64 max")
    h.assert_true(_ParseDigits.i64("9223372036854775808") is None)

primitive \nodoc\ _TestOptionalU64
  """
  Fails the test unless `actual` equals `expected`, both numbers or both
  `None`, and names both values when they differ.
  """
  fun apply(
    h: TestHelper,
    expected: (U64 | None),
    actual: (U64 | None),
    what: String)
  =>
    match (expected, actual)
    | (let x: U64, let y: U64) => h.assert_eq[U64](x, y, what)
    | (None, None) => None
    else
      h.fail(what + ": expected " + _TestShow(expected) + ", got " +
        _TestShow(actual))
    end

primitive \nodoc\ _TestOptionalI64
  fun apply(
    h: TestHelper,
    expected: (I64 | None),
    actual: (I64 | None),
    what: String)
  =>
    match (expected, actual)
    | (let x: I64, let y: I64) => h.assert_eq[I64](x, y, what)
    | (None, None) => None
    else
      h.fail(what + ": expected " + _TestShow(expected) + ", got " +
        _TestShow(actual))
    end

primitive \nodoc\ _TestShow
  fun apply(v: (U64 | I64 | None)): String =>
    match \exhaustive\ v
    | let n: U64 => n.string()
    | let n: I64 => n.string()
    | None => "None"
    end
