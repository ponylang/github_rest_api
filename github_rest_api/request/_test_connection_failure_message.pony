use "net"
use "pony_test"

class \nodoc\ _TestConnectionFailureMessage is UnitTest
  fun name(): String => "request/connection-failure-message/all-reasons"

  fun ref apply(h: TestHelper) =>
    h.assert_eq[String](
      "DNS resolution failed", _ConnectionFailureMessage(ConnectionFailedDNS))
    h.assert_eq[String](
      "Unable to connect", _ConnectionFailureMessage(ConnectionFailedTCP))
    h.assert_eq[String](
      "SSL handshake failed", _ConnectionFailureMessage(ConnectionFailedSSL))
    h.assert_eq[String](
      "Connection timed out",
      _ConnectionFailureMessage(ConnectionFailedTimeout))
    h.assert_eq[String](
      "Connect timer failed",
      _ConnectionFailureMessage(ConnectionFailedTimerError))
