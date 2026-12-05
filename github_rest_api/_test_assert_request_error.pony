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
        h.assert_true(a.reason is x.reason, "wrong connection failure reason")
      end
    | let _: req.InvalidURL => None
    | req.RequestNotSent => None
    | req.ConnectionClosedEarly => None
    | req.InvalidHTTPResponse => None
    | let x: req.UnexpectedStatus =>
      match actual
      | let a: req.UnexpectedStatus =>
        h.assert_eq[U16](x.status, a.status)
        h.assert_eq[String](x.response_body, a.response_body)
      end
    | let x: req.RedirectRefused =>
      match actual
      | let a: req.RedirectRefused => h.assert_eq[U16](x.status, a.status)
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
    | req.InvalidHTTPResponse => "InvalidHTTPResponse"
    | let _: req.UnexpectedStatus => "UnexpectedStatus"
    | let _: req.RedirectRefused => "RedirectRefused"
    | req.InvalidJSON => "InvalidJSON"
    | req.ConversionFailed => "ConversionFailed"
    end
