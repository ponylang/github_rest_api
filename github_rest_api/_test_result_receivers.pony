use "json"
use "net"
use "promises"
use "pony_test"
use req = "request"

primitive \nodoc\ _TestStringConverter is req.JSONConverter[String]
  fun apply(json: JSONNav, creds: req.Credentials): String ? =>
    json("value").as_string()?

class \nodoc\ _TestDeletedResultReceiverSuccess is UnitTest
  fun name(): String => "result-receivers/deleted/success"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[req.DeletedOrError]
    p.next[None](
      {(result: req.DeletedOrError)(h) =>
        match \exhaustive\ result
        | let _: req.Deleted =>
          h.complete(true)
        | let e: req.RequestError =>
          h.fail(
            "Expected Deleted, got RequestError: " +
              e.message())
          h.complete(false)
        end
      })
    let receiver = req.DeletedResultReceiver(p)
    receiver.success()

class \nodoc\ _TestDeletedResultReceiverFailure is UnitTest
  fun name(): String => "result-receivers/deleted/failure"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[req.DeletedOrError]
    p.next[None](
      {(result: req.DeletedOrError)(h) =>
        match \exhaustive\ result
        | let _: req.Deleted =>
          h.fail(
            "Expected RequestError, got Deleted")
          h.complete(false)
        | let e: req.RequestError =>
          _TestAssertRequestError(h, req.UnexpectedStatus(404, "not found"), e)
          h.complete(true)
        end
      })
    let receiver = req.DeletedResultReceiver(p)
    receiver.failure(req.UnexpectedStatus(404, "not found"))

class \nodoc\ _TestBoolResultReceiverSuccessTrue is UnitTest
  fun name(): String =>
    "result-receivers/bool/success-true"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[req.BoolOrError]
    p.next[None](
      {(result: req.BoolOrError)(h) =>
        match \exhaustive\ result
        | let b: Bool =>
          h.assert_true(b, "Expected true")
          h.complete(true)
        | let e: req.RequestError =>
          h.fail(
            "Expected Bool, got RequestError: " +
              e.message())
          h.complete(false)
        end
      })
    let receiver = req.BoolResultReceiver(p)
    receiver.success(true)

class \nodoc\ _TestBoolResultReceiverSuccessFalse is UnitTest
  fun name(): String =>
    "result-receivers/bool/success-false"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[req.BoolOrError]
    p.next[None](
      {(result: req.BoolOrError)(h) =>
        match \exhaustive\ result
        | let b: Bool =>
          h.assert_false(b, "Expected false")
          h.complete(true)
        | let e: req.RequestError =>
          h.fail(
            "Expected Bool, got RequestError: " +
              e.message())
          h.complete(false)
        end
      })
    let receiver = req.BoolResultReceiver(p)
    receiver.success(false)

class \nodoc\ _TestBoolResultReceiverFailure is UnitTest
  fun name(): String =>
    "result-receivers/bool/failure"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[req.BoolOrError]
    p.next[None](
      {(result: req.BoolOrError)(h) =>
        match \exhaustive\ result
        | let _: Bool =>
          h.fail(
            "Expected RequestError, got Bool")
          h.complete(false)
        | let e: req.RequestError =>
          _TestAssertRequestError(
            h, req.UnexpectedStatus(422, "unprocessable"), e)
          h.complete(true)
        end
      })
    let receiver = req.BoolResultReceiver(p)
    receiver.failure(req.UnexpectedStatus(422, "unprocessable"))

class \nodoc\ _TestResultReceiverSuccess is UnitTest
  fun name(): String =>
    "result-receivers/json/success"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[(String | req.RequestError)]
    p.next[None](
      {(result: (String | req.RequestError))(h) =>
        match \exhaustive\ result
        | let s: String =>
          h.assert_eq[String]("hello", s)
          h.complete(true)
        | let e: req.RequestError =>
          h.fail(
            "Expected String, got RequestError: " +
              e.message())
          h.complete(false)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let receiver =
      req.ResultReceiver[String](
        creds, p, _TestStringConverter)
    let obj = JSONObject.update("value", "hello")
    receiver.success(JSONNav(obj))

class \nodoc\ _TestResultReceiverConverterError is UnitTest
  fun name(): String =>
    "result-receivers/json/converter-error"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[(String | req.RequestError)]
    p.next[None](
      {(result: (String | req.RequestError))(h) =>
        match \exhaustive\ result
        | let _: String =>
          h.fail(
            "Expected RequestError, got String")
          h.complete(false)
        | let e: req.RequestError =>
          h.assert_true(e is req.ConversionFailed)
          // The fixed text keeps the response body out of the message.
          h.assert_eq[String]("Unable to convert json response", e.message())
          h.complete(true)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let receiver =
      req.ResultReceiver[String](
        creds, p, _TestStringConverter)
    receiver.success(
      JSONNav(JSONObject.update("body", "private-body")))

class \nodoc\ _TestResultReceiverFailure is UnitTest
  fun name(): String =>
    "result-receivers/json/failure"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[(String | req.RequestError)]
    p.next[None](
      {(result: (String | req.RequestError))(h) =>
        match \exhaustive\ result
        | let _: String =>
          h.fail(
            "Expected RequestError, got String")
          h.complete(false)
        | let e: req.RequestError =>
          _TestAssertRequestError(
            h, req.UnexpectedStatus(500, "server error"), e)
          h.complete(true)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let receiver =
      req.ResultReceiver[String](
        creds, p, _TestStringConverter)
    receiver.failure(req.UnexpectedStatus(500, "server error"))

class \nodoc\ _TestPaginatedResultReceiverSuccess is UnitTest
  fun name(): String =>
    "result-receivers/paginated/success"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p =
      Promise[
        (PaginatedList[String] | req.RequestError)]
    p.next[None](
      {(result:
        (PaginatedList[String] | req.RequestError))
        (h)
      =>
        match \exhaustive\ result
        | let pl: PaginatedList[String] =>
          h.assert_eq[USize](
            1, pl.results.size())
          try
            h.assert_eq[String](
              "item1", pl.results(0)?)
          else
            h.fail("Failed to access results(0)")
          end
          h.complete(true)
        | let e: req.RequestError =>
          h.fail(
            "Expected PaginatedList, " +
              "got RequestError: " + e.message())
          h.complete(false)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)
    let receiver =
      PaginatedResultReceiver[String](
        creds, p, converter)
    let arr = JSONArray
      .push(JSONObject.update("value", "item1"))
    receiver.success(JSONNav(arr), "")

class \nodoc\ _TestPaginatedResultReceiverConverterError is UnitTest
  fun name(): String =>
    "result-receivers/paginated/converter-error"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p =
      Promise[
        (PaginatedList[String] | req.RequestError)]
    p.next[None](
      {(result:
        (PaginatedList[String] | req.RequestError))
        (h)
      =>
        match \exhaustive\ result
        | let _: PaginatedList[String] =>
          h.fail(
            "Expected RequestError, " +
              "got PaginatedList")
          h.complete(false)
        | let e: req.RequestError =>
          h.assert_true(e is req.ConversionFailed)
          // The fixed text keeps the response body out of the message.
          h.assert_eq[String]("Unable to convert json response", e.message())
          h.complete(true)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)
    let receiver =
      PaginatedResultReceiver[String](
        creds, p, converter)
    receiver.success(
      JSONNav(
        JSONArray.push(JSONObject.update("body", "private-body"))),
      "")

class \nodoc\ _TestPaginatedResultReceiverNotAnArray is UnitTest
  fun name(): String =>
    "result-receivers/paginated/not-an-array"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p =
      Promise[
        (PaginatedList[String] | req.RequestError)]
    p.next[None](
      {(result:
        (PaginatedList[String] | req.RequestError))
        (h)
      =>
        match \exhaustive\ result
        | let _: PaginatedList[String] =>
          h.fail(
            "Expected RequestError, " +
              "got PaginatedList")
          h.complete(false)
        | let e: req.RequestError =>
          h.assert_true(e is req.ConversionFailed)
          // The fixed text keeps the response body out of the message.
          h.assert_eq[String]("Unable to convert json response", e.message())
          h.complete(true)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)
    let receiver =
      PaginatedResultReceiver[String](
        creds, p, converter)
    receiver.success(
      JSONNav(JSONObject.update("body", "private-body")), "")

class \nodoc\ _TestPaginatedResultReceiverFailure is UnitTest
  fun name(): String =>
    "result-receivers/paginated/failure"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p =
      Promise[
        (PaginatedList[String] | req.RequestError)]
    p.next[None](
      {(result:
        (PaginatedList[String] | req.RequestError))
        (h)
      =>
        match \exhaustive\ result
        | let _: PaginatedList[String] =>
          h.fail(
            "Expected RequestError, " +
              "got PaginatedList")
          h.complete(false)
        | let e: req.RequestError =>
          _TestAssertRequestError(h, req.UnexpectedStatus(403, "forbidden"), e)
          h.complete(true)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)
    let receiver =
      PaginatedResultReceiver[String](
        creds, p, converter)
    receiver.failure(req.UnexpectedStatus(403, "forbidden"))

class \nodoc\ _TestSearchResultReceiverSuccess is UnitTest
  fun name(): String =>
    "result-receivers/search/success"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p =
      Promise[
        (SearchResults[String] | req.RequestError)]
    p.next[None](
      {(result:
        (SearchResults[String] | req.RequestError))
        (h)
      =>
        match \exhaustive\ result
        | let sr: SearchResults[String] =>
          h.assert_eq[I64](42, sr.total_count)
          h.assert_false(sr.incomplete_results)
          h.assert_eq[USize](1, sr.items.size())
          try
            h.assert_eq[String](
              "result1", sr.items(0)?)
          else
            h.fail("Failed to access items(0)")
          end
          h.complete(true)
        | let e: req.RequestError =>
          h.fail(
            "Expected SearchResults, " +
              "got RequestError: " + e.message())
          h.complete(false)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)
    let receiver =
      SearchResultReceiver[String](
        creds, p, converter)
    let items_arr = JSONArray
      .push(JSONObject.update("value", "result1"))
    let envelope = JSONObject
      .update("total_count", I64(42))
      .update("incomplete_results", false)
      .update("items", items_arr)
    receiver.success(JSONNav(envelope), "")

class \nodoc\ _TestSearchResultReceiverConverterError is UnitTest
  fun name(): String =>
    "result-receivers/search/converter-error"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p =
      Promise[
        (SearchResults[String] | req.RequestError)]
    p.next[None](
      {(result:
        (SearchResults[String] | req.RequestError))
        (h)
      =>
        match \exhaustive\ result
        | let _: SearchResults[String] =>
          h.fail(
            "Expected RequestError, " +
              "got SearchResults")
          h.complete(false)
        | let e: req.RequestError =>
          h.assert_true(e is req.ConversionFailed)
          // The fixed text keeps the response body out of the message.
          h.assert_eq[String]("Unable to convert json response", e.message())
          h.complete(true)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)
    let receiver =
      SearchResultReceiver[String](
        creds, p, converter)
    receiver.success(
      JSONNav(JSONObject.update("body", "private-body")), "")

class \nodoc\ _TestSearchResultReceiverFailure is UnitTest
  fun name(): String =>
    "result-receivers/search/failure"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p =
      Promise[
        (SearchResults[String] | req.RequestError)]
    p.next[None](
      {(result:
        (SearchResults[String] | req.RequestError))
        (h)
      =>
        match \exhaustive\ result
        | let _: SearchResults[String] =>
          h.fail(
            "Expected RequestError, " +
              "got SearchResults")
          h.complete(false)
        | let e: req.RequestError =>
          _TestAssertRequestError(
            h, req.UnexpectedStatus(401, "unauthorized"), e)
          h.complete(true)
        end
      })
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root))
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)
    let receiver =
      SearchResultReceiver[String](
        creds, p, converter)
    receiver.failure(req.UnexpectedStatus(401, "unauthorized"))
