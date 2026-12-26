use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _CommitStatusTests
  fun tests(test: PonyTest) =>
    test(_TestCommitStatusFields)
    test(_TestRepeatedStatusContext)
    test(_TestCombinedStatusFields)
    test(_TestCombinedStatusPrevious)
    test(_TestCombinedStatusMoved)
    test(_TestCombinedStatus("48924", 200))
    test(_TestCombinedStatus("48925", 404))
    test(_TestCombinedStatus("48926", 200 where malformed = true))
    test(_TestFollowsNextPage[CommitStatus](
      "commit-statuses/history",
      "48922",
      JSONArray.push(data("new")).print(),
      JSONArray.push(data("old")).print(),
      "new",
      "old",
      {(v: CommitStatus): String => v.state } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        GetCommitStatuses._apply_at(base_url, "o", "r", "sha", creds)
      } val where authenticated = true))
    test(_TestFollowsNextPage[CommitStatus](
      "commit-statuses/combined",
      "48923",
      page("first").print(),
      page("second").print(),
      "first",
      "second",
      {(v: CommitStatus): String => v.context } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        GetCombinedCommitStatus._apply_at(base_url, "o", "r", "sha", creds)
          .next[(PaginatedList[CommitStatus] | req.RequestError)](
            {(result: CombinedCommitStatusOrError)
              : (PaginatedList[CommitStatus] | req.RequestError)
            =>
              match \exhaustive\ result
              | let v: CombinedCommitStatus => v.statuses
              | let e: req.RequestError => e
              end
            })
      } val where authenticated = true))
    test(_TestInvalidPathSegmentError[PaginatedList[CommitStatus]](
      "commit-statuses/statuses/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        GetCommitStatuses._apply_at(
          "https://example.invalid", "", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CommitStatus]](
      "commit-statuses/statuses/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        GetCommitStatuses._apply_at(
          "https://example.invalid", "o", ".", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CommitStatus]](
      "commit-statuses/statuses/ref",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        GetCommitStatuses._apply_at(
          "https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[CommitStatus]](
      "commit-statuses/statuses/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        GetCommitStatuses._apply_at("https://bad{", "o", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CommitStatus]](
      "commit-statuses/statuses/query",
      "Expected a commit URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x")
            .update("url", "https://example.invalid/commit?")
          CommitJSONConverter(JSONNav(obj), "", creds)?.get_statuses()
        else
          Promise[(PaginatedList[CommitStatus] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[CommitStatus]](
      "commit-statuses/statuses/fragment",
      "Expected a commit URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x")
            .update("url", "https://example.invalid/commit#")
          CommitSummaryJSONConverter(JSONNav(obj), creds)?.get_statuses()
        else
          Promise[(PaginatedList[CommitStatus] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[CombinedCommitStatus](
      "commit-statuses/status/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CombinedCommitStatusOrError] =>
        GetCombinedCommitStatus._apply_at(
          "https://example.invalid", "", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[CombinedCommitStatus](
      "commit-statuses/status/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CombinedCommitStatusOrError] =>
        GetCombinedCommitStatus._apply_at(
          "https://example.invalid", "o", ".", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[CombinedCommitStatus](
      "commit-statuses/status/ref",
      "Git reference cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[CombinedCommitStatusOrError] =>
        GetCombinedCommitStatus._apply_at(
          "https://example.invalid", "o", "r", "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[CombinedCommitStatus](
      "commit-statuses/status/template",
      {(creds: req.Credentials): Promise[CombinedCommitStatusOrError] =>
        GetCombinedCommitStatus._apply_at(
          "https://bad{", "o", "r", "abc", creds)
      } val))
    test(_TestInvalidPathSegmentError[CombinedCommitStatus](
      "commit-statuses/status/query",
      "Expected a commit URL without a query or fragment",
      {(creds: req.Credentials): Promise[CombinedCommitStatusOrError] =>
        try
          let obj = _TestCommitJSON("x")
            .update("url", "https://example.invalid/commit?")
          CommitJSONConverter(JSONNav(obj), "", creds)?.get_combined_status()
        else
          Promise[CombinedCommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[CombinedCommitStatus](
      "commit-statuses/status/fragment",
      "Expected a commit URL without a query or fragment",
      {(creds: req.Credentials): Promise[CombinedCommitStatusOrError] =>
        try
          let obj = _TestCommitJSON("x")
            .update("url", "https://example.invalid/commit#")
          CommitSummaryJSONConverter(JSONNav(obj), creds)?.get_combined_status()
        else
          Promise[CombinedCommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val))

  fun data(state: String): JSONObject =>
    JSONObject
      .update("id", I64(62561510701))
      .update("state", state)
      .update("context", "build")
      .update("url", "api")
      .update("created_at", "created")
      .update("updated_at", "updated")
      .update("description", None)
      .update("target_url", None)

  fun page(context: String): JSONObject =>
    let item = data("success").update("context", context)
    JSONObject
      .update("state", "failure")
      .update("sha", "sha")
      .update("total_count", I64(13))
      .update("statuses", JSONArray.push(item))

class \nodoc\ _TestRepeatedStatusContext is UnitTest
  fun name(): String => "commit-statuses/repeated-context"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let port = "48927"
    let url = _TestURL(_TestHost(), port, "")
    let body: String =
      JSONArray
        .push(_CommitStatusTests.data("success"))
        .push(_CommitStatusTests.data("pending").update("id", I64(62561510699)))
        .print()
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, url, creds) =>
          GetCommitStatuses._apply_at(url, "o", "r", "sha", creds)
            .next[None](
              {(result: (PaginatedList[CommitStatus] | req.RequestError)) =>
                match \exhaustive\ result
                | let page: PaginatedList[CommitStatus] =>
                  let reports = page.results
                  h.assert_eq[USize](2, reports.size())
                  try
                    h.assert_eq[I64](62561510701, reports(0)?.id)
                    h.assert_eq[String]("success", reports(0)?.state)
                    h.assert_eq[I64](62561510699, reports(1)?.id)
                    h.assert_eq[String]("pending", reports(1)?.state)
                  else h.fail("expected both reports for build")
                  end
                | let e: req.RequestError => h.fail(e.message())
                end
                h.complete(true)
              })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCommitStatusFields is UnitTest
  fun name(): String => "commit-statuses/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _CommitStatusTests.data("future")
    let converter = CommitStatusJSONConverter
    let creds = _TestDummyCredentials(h)
    let v = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](62561510701, v.id)
    h.assert_eq[String]("future", v.state)
    h.assert_eq[String]("build", v.context)
    h.assert_eq[String]("api", v.url)
    h.assert_eq[String]("created", v.created_at)
    h.assert_eq[String]("updated", v.updated_at)
    h.assert_true(v.description is None)
    h.assert_true(v.target_url is None)
    let full = obj
      .update("description", "done")
      .update("target_url", "details")
    let extra = converter(JSONNav(full), creds)?
    h.assert_eq[String]("done", extra.description as String)
    h.assert_eq[String]("details", extra.target_url as String)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "id"; "state"; "context"; "url"; "created_at"; "updated_at"
        "description"; "target_url" ])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("id", None); ("state", None); ("context", None); ("url", None)
        ("created_at", None); ("updated_at", None); ("id", "7")
        ("state", false); ("context", false); ("url", false)
        ("created_at", false); ("updated_at", false)
        ("description", false); ("target_url", false) ])

class \nodoc\ _TestCombinedStatusFields is UnitTest
  fun name(): String => "commit-statuses/combined-fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _CommitStatusTests.page("build")
    let converter = CombinedCommitStatusJSONConverter
    let creds = _TestDummyCredentials(h)
    let v = converter(JSONNav(obj), "", creds)?
    h.assert_eq[String]("failure", v.state)
    h.assert_eq[String]("sha", v.sha)
    h.assert_eq[I64](13, v.total_count)
    h.assert_eq[USize](1, v.statuses.results.size())
    h.assert_eq[String]("success", v.statuses.results(0)?.state)
    let empty = obj
      .update("state", "pending")
      .update("total_count", I64(0))
      .update("statuses", JSONArray)
    let pending = converter(JSONNav(empty), "", creds)?
    h.assert_eq[String]("pending", pending.state)
    h.assert_eq[I64](0, pending.total_count)
    h.assert_eq[USize](0, pending.statuses.results.size())
    h.assert_true(pending.statuses.next_page() is None)
    let item = _CommitStatusTests.data("success")
    let items = JSONArray.push(item).push(item.update("context", "lint"))
    let future = obj.update("state", "future").update("statuses", items)
    let other = converter(JSONNav(future), "", creds)?
    h.assert_eq[String]("future", other.state)
    h.assert_eq[String]("build", other.statuses.results(0)?.context)
    h.assert_eq[String]("lint", other.statuses.results(1)?.context)
    let invalid: Array[JSONValue] val =
      [ JSONArray; obj.remove("state"); obj.remove("sha")
        obj.remove("total_count"); obj.remove("statuses")
        obj.update("state", None); obj.update("sha", None)
        obj.update("total_count", None); obj.update("statuses", None)
        obj.update("state", false); obj.update("sha", false)
        obj.update("total_count", "1"); obj.update("statuses", JSONObject)
        obj.update("statuses", items.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        converter(JSONNav(bad), "", creds)?
        h.fail("Expected malformed combined status to fail conversion")
      end
    end
    let next = obj.remove("state").remove("total_count")
    let page = _CombinedStatusPage("sha")
    let ok = page(JSONNav(next), "", creds)?
    h.assert_eq[String]("build", ok.results(0)?.context)
    try
      page(JSONNav(next.update("sha", "moved")), "", creds)?
      h.fail("Expected a different commit SHA to fail conversion")
    end

class \nodoc\ _TestCombinedStatusPrevious is UnitTest
  fun name(): String => "commit-statuses/previous"

  fun ref apply(h: TestHelper) ? =>
    let page =
      _CombinedStatusPage("sha")(
        JSONNav(_CommitStatusTests.page("build")),
        "</relative>; rel=\"prev\"",
        _TestDummyCredentials(h))?
    h.long_test(2_000_000_000)
    match page.prev_page()
    | let p: Promise[(PaginatedList[CommitStatus] | req.RequestError)] =>
      p.next[None]({(result: (PaginatedList[CommitStatus] | req.RequestError))
      =>
        match result
        | let _: req.InvalidURL => h.complete(true)
        else h.complete(false)
        end
      })
    else h.complete(false)
    end

class \nodoc\ _TestCombinedStatusMoved is UnitTest
  fun name(): String => "commit-statuses/moved"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let port = "48928"
    let url = _TestURL(_TestHost(), port, "/page2")
    let combined =
      CombinedCommitStatusJSONConverter(
        JSONNav(_CommitStatusTests.page("build")),
        "<" + url + ">; rel=\"next\"",
        creds)?
    let body: String =
      _CommitStatusTests.page("lint").update("sha", "moved").print()
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, combined) =>
          match combined.statuses.next_page()
          | let p: Promise[(PaginatedList[CommitStatus] | req.RequestError)] =>
            p.next[None](
              {(result: (PaginatedList[CommitStatus] | req.RequestError)) =>
                h.assert_true(result is req.ConversionFailed)
                h.complete(true)
              })
          else h.complete(false)
          end
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestCombinedStatus is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "commit-statuses/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        let path = "/repos/o/r/commits/sha/status"
        if not request.at("GET " + path + " HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _CommitStatusTests.page("build")
        let body =
          if malformed then obj.update("statuses", false).print()
          else obj.print()
          end
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + consume body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, malformed) =>
          GetCombinedCommitStatus._apply_at(url, "o", "r", "sha", creds)
            .next[None]({(result: CombinedCommitStatusOrError) =>
              match result
              | let v: CombinedCommitStatus
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("failure", v.state)
                h.assert_eq[I64](13, v.total_count)
                h.assert_eq[String]("sha", v.sha)
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status == 404 =>
                _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
