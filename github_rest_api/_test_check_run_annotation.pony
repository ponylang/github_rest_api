use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CheckRunAnnotationTests
  fun tests(test: PonyTest) =>
    test(_TestCheckRunAnnotationFields)
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRunAnnotation]](
      "check-run-annotations/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        GetCheckRunAnnotations._apply_at(
          "https://example.invalid", ".", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRunAnnotation]](
      "check-run-annotations/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        GetCheckRunAnnotations._apply_at(
          "https://example.invalid", "o", "..", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRunAnnotation]](
      "check-run-annotations/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/?", creds)?
            .get_check_run_annotations(7)
        else
          Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CheckRunAnnotation]](
      "check-run-annotations/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid/#", creds)?
            .get_check_run_annotations(7)
        else
          Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestFollowsNextPage[CheckRunAnnotation](
      "check-run-annotations/next",
      "50604",
      JSONArray.push(data("first")).print(),
      JSONArray.push(data("second")).print(),
      "first",
      "second",
      {(item: CheckRunAnnotation): String => item.path } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        GetCheckRunAnnotations._apply_at(base_url, "o", "r", 7, creds)
      } val where authenticated = true))
    test(_TestCheckRunAnnotations("50605", 200))
    test(_TestCheckRunAnnotations("50606", 200, true))
    test(_TestCheckRunAnnotations("50607", 404))

  fun data(path: String): JSONObject =>
    JSONObject
      .update("path", path)
      .update("start_line", I64(3))
      .update("end_line", I64(7))
      .update("start_column", None)
      .update("end_column", None)
      .update("annotation_level", None)
      .update("title", None)
      .update("message", None)
      .update("raw_details", None)
      .update("blob_href", "link")

class \nodoc\ _TestCheckRunAnnotationFields is UnitTest
  fun name(): String => "check-run-annotations/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _CheckRunAnnotationTests.data("file")
    let converter = CheckRunAnnotationJSONConverter
    let creds = _TestDummyCredentials(h)
    let item = converter(JSONNav(obj), creds)?
    h.assert_eq[String]("file", item.path)
    h.assert_eq[I64](3, item.start_line)
    h.assert_eq[I64](7, item.end_line)
    h.assert_eq[String]("link", item.blob_href)
    h.assert_true(item.start_column is None)
    h.assert_true(item.end_column is None)
    h.assert_true(item.annotation_level is None)
    h.assert_true(item.title is None)
    h.assert_true(item.message is None)
    h.assert_true(item.raw_details is None)
    let full = obj
      .update("end_line", I64(3))
      .update("start_column", I64(4))
      .update("end_column", I64(8))
      .update("annotation_level", "future")
      .update("title", "title")
      .update("message", "message")
      .update("raw_details", "details")
    let extra = converter(JSONNav(full), creds)?
    h.assert_eq[I64](4, extra.start_column as I64)
    h.assert_eq[I64](8, extra.end_column as I64)
    h.assert_eq[String]("future", extra.annotation_level as String)
    h.assert_eq[String]("title", extra.title as String)
    h.assert_eq[String]("message", extra.message as String)
    h.assert_eq[String]("details", extra.raw_details as String)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "path"; "start_line"; "end_line"; "start_column"; "end_column"
        "annotation_level"; "title"; "message"; "raw_details"; "blob_href" ])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("path", None); ("start_line", None); ("end_line", None)
        ("blob_href", None); ("path", false); ("start_line", "3")
        ("end_line", "7"); ("start_column", "4"); ("end_column", false)
        ("annotation_level", false); ("title", false); ("message", false)
        ("raw_details", false); ("blob_href", false) ])

class \nodoc\ iso _TestCheckRunAnnotations is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "check-run-annotations/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _WorkflowDispatchTests.repo(url, creds)?
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        let path = "/mock/check-runs/160484877392/annotations"
        if not request.at("GET " + path + " HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let body = if malformed then "[{}]" else "[]" end
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, malformed) =>
          repo.get_check_run_annotations(160484877392)
            .next[None](
              {(result: (PaginatedList[CheckRunAnnotation] | req.RequestError))
              =>
                match result
                | let page: PaginatedList[CheckRunAnnotation]
                  if (status == 200) and not malformed
                =>
                  h.assert_eq[USize](0, page.results.size())
                  h.assert_true(page.next_page() is None)
                | req.ConversionFailed if malformed => None
                | let e: req.UnexpectedStatus if status == 404 =>
                  _TestAssertRequestError(
                    h, req.UnexpectedStatus(404, "oops"), e)
                | let e: req.RequestError => h.fail(e.message())
                else h.fail("expected a request error")
                end
                h.complete(true)
              })
        } val)
    h.dispose_when_done(listener)
