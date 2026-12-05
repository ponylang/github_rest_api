use "net"
use "pony_test"

class \nodoc\ _TestRequestErrorKinds is UnitTest
  """
  Each kind keeps the fields it was built with, and `message()` gives the
  library's text for it.
  """
  fun name(): String => "request/request-error/kinds"

  fun ref apply(h: TestHelper) =>
    let failed = ConnectionFailed(ConnectionFailedTimeout)
    h.assert_true(failed.reason is ConnectionFailedTimeout)
    h.assert_eq[String]("Connection timed out", failed.message())

    h.assert_eq[String]("bad", InvalidURL("bad").message())

    h.assert_eq[String]("Failed to send request", RequestNotSent.message())
    h.assert_eq[String](
      "Connection closed before response completed",
      ConnectionClosedEarly.message())
    h.assert_eq[String]("HTTP parse error", InvalidHTTPResponse.message())

    let unexpected = UnexpectedStatus(404, "gone")
    h.assert_eq[U16](404, unexpected.status)
    h.assert_eq[String]("gone", unexpected.response_body)
    h.assert_eq[String]("Unexpected HTTP status 404", unexpected.message())

    let refused = RedirectRefused(307, "Too many redirects")
    h.assert_eq[U16](307, refused.status)
    h.assert_eq[String]("Too many redirects", refused.message())

    h.assert_eq[String]("Failed to parse response", InvalidJSON.message())

    h.assert_eq[String](
      "Rate limited by GitHub; retry at 2026-12-05 00:12:23 UTC",
      RateLimited(403, "", 1796429543).message())
    h.assert_eq[String](
      "Rate limited by GitHub", RateLimited(429, "", None).message())
    h.assert_eq[String](
      "Rate limited by GitHub; retry at epoch -5",
      RateLimited(403, "", -5).message())
    h.assert_eq[String](
      "Rate limited by GitHub; retry at epoch 9223372036854775807",
      RateLimited(403, "", I64.max_value()).message())
    let limited = RateLimited(403, "body", 2)
    h.assert_eq[U16](403, limited.status)
    h.assert_eq[String]("body", limited.response_body)

    h.assert_eq[String](
      "Unable to convert json response", ConversionFailed.message())
