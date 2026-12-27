use http_client = "http_client"
use "pony_test"

class \nodoc\ iso _TestSendFailure is UnitTest
  fun name(): String => "request/send-failure"

  fun ref apply(h: TestHelper) =>
    h.assert_true(_SendFailure(http_client.SendRequestOK) is None)
    h.assert_true(
      _SendFailure(http_client.ConnectionClosed) is
        http_client.ConnectionClosed)
    h.assert_true(
      _SendFailure(http_client.ResponsePending) is
        http_client.ResponsePending)
