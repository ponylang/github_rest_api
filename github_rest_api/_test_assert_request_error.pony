use "pony_test"
use req = "request"

primitive \nodoc\ _TestAssertRequestError
  """
  Fails the test unless `actual` is the same kind of `RequestError` as
  `expected` and every field and `message()` are equal.
  """
  fun apply(
    h: TestHelper,
    expected: req.RequestError,
    actual: req.RequestError)
  =>
    if not h.assert_eq[String](
      _TestErrorKind(expected),
      _TestErrorKind(actual),
      "wrong kind of RequestError: " + actual.message())
    then
      return
    end
    match \exhaustive\ expected
    | let x: req.ConnectionFailed =>
      match actual
      | let a: req.ConnectionFailed =>
        h.assert_true(
          a.reason() is x.reason(), "wrong connection failure reason")
      end
    | let _: req.InvalidURL => None
    | req.RequestNotSent => None
    | req.ConnectionClosedEarly => None
    | req.RequestTimedOut => None
    | req.InvalidHTTPResponse => None
    | let x: req.UnexpectedStatus =>
      match actual
      | let a: req.UnexpectedStatus =>
        h.assert_eq[U16](x.status(), a.status())
        h.assert_eq[String](x.response_body(), a.response_body())
      end
    | let x: req.RateLimited =>
      match actual
      | let a: req.RateLimited =>
        h.assert_eq[U16](x.status(), a.status())
        h.assert_eq[String](x.response_body(), a.response_body())
        h.assert_true(
          _TestSameI64(x.retry_at(), a.retry_at()),
          "retry_at: expected " + _TestShowOptional(x.retry_at()) + ", got " +
            _TestShowOptional(a.retry_at()))
      end
    | let x: req.RedirectRefused =>
      match actual
      | let a: req.RedirectRefused => h.assert_eq[U16](x.status(), a.status())
      end
    | req.InvalidJSON => None
    | req.ConversionFailed => None
    end
    h.assert_eq[String](expected.message(), actual.message())

primitive \nodoc\ _TestErrorKind
  fun apply(err: req.RequestError): String =>
    match \exhaustive\ err
    | let _: req.ConnectionFailed => "ConnectionFailed"
    | let _: req.InvalidURL => "InvalidURL"
    | req.RequestNotSent => "RequestNotSent"
    | req.ConnectionClosedEarly => "ConnectionClosedEarly"
    | req.RequestTimedOut => "RequestTimedOut"
    | req.InvalidHTTPResponse => "InvalidHTTPResponse"
    | let _: req.UnexpectedStatus => "UnexpectedStatus"
    | let _: req.RateLimited => "RateLimited"
    | let _: req.RedirectRefused => "RedirectRefused"
    | req.InvalidJSON => "InvalidJSON"
    | req.ConversionFailed => "ConversionFailed"
    end

primitive \nodoc\ _TestSameI64
  fun apply(a: (I64 | None), b: (I64 | None)): Bool =>
    match (a, b)
    | (let x: I64, let y: I64) => x == y
    | (None, None) => true
    else false
    end

primitive \nodoc\ _TestShowOptional
  fun apply(v: (I64 | None)): String =>
    match \exhaustive\ v
    | let n: I64 => n.string()
    | None => "None"
    end
