use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ActionsCacheTests
  fun data(key: String): JSONObject =>
    JSONObject
      .update("id", I64(12568062220))
      .update("ref", "refs/heads/main")
      .update("key", key)
      .update("version", "v1")
      .update("created_at", "2026-12-21T15:00:00Z")
      .update("last_accessed_at", "2026-12-22T15:37:11.371577Z")
      .update("size_in_bytes", I64(5000000000))

  fun page(key: String): String =>
    JSONObject.update("actions_caches", JSONArray.push(data(key))).print()

  fun tests(test: PonyTest) =>
    test(_TestActionsCacheFields)
    test(_TestActionsCachePage)
    test(_TestActionsCacheResponse("51710", 404))
    test(_TestActionsCacheResponse("51711", 200))
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[ActionsCache]](
        "actions-caches/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
        =>
          GetRepositoryActionsCaches._apply_at("https://x", owner, repo, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[ActionsCache]](
      "actions-caches/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        GetRepositoryActionsCaches._apply_at("https://bad{", "o", "r", creds)
      } val))
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[ActionsCache]](
        "actions-caches/" + name,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
        =>
          _ActionsCacheTests.via_repo("https://x" + suffix, creds)
        } val))
    end
    for (name, port, oo) in
      [("functional", "51712", false); ("oo", "51713", true)].values()
    do
      test(_TestFollowsNextPage[ActionsCache](
        "actions-caches/next/" + name,
        port,
        page("one"),
        page("two"),
        "one",
        "two",
        {(item: ActionsCache): String => item.key } val,
        {(base: String, creds: req.Credentials)(oo)
          : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
        =>
          if oo then _ActionsCacheTests.via_repo(base, creds)
          else GetRepositoryActionsCaches._apply_at(base, "o", "r", creds)
          end
        } val where authenticated = true))
    end

  fun via_repo(base: String, creds: req.Credentials)
    : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
  =>
    try
      _WorkflowDispatchTests.repo(base, creds)?.get_actions_caches()
    else
      Promise[(PaginatedList[ActionsCache] | req.RequestError)]
        .> apply(req.ConversionFailed)
    end

class \nodoc\ _TestActionsCacheFields is UnitTest
  fun name(): String => "actions-caches/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = _ActionsCacheTests.data("build")
    let item = ActionsCacheJSONConverter(JSONNav(obj), creds)?
    h.assert_eq[I64](12568062220, item.id)
    h.assert_eq[String]("refs/heads/main", item.reference)
    h.assert_eq[String]("build", item.key)
    h.assert_eq[String]("v1", item.version)
    h.assert_eq[String]("2026-12-21T15:00:00Z", item.created_at)
    h.assert_eq[String]("2026-12-22T15:37:11.371577Z", item.last_accessed_at)
    h.assert_eq[I64](5000000000, item.size_in_bytes)
    for field in obj.keys() do
      let invalid =
        [obj.remove(field); obj.update(field, None); obj.update(field, false)]
      for value in invalid.values() do
        try
          ActionsCacheJSONConverter(JSONNav(value), creds)?
          h.fail("accepted " + value.print())
        end
      end
    end

class \nodoc\ _TestActionsCachePage is UnitTest
  fun name(): String => "actions-caches/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("actions_caches", JSONArray)
    let convert =
      _NamedArrayPage[ActionsCache]("actions_caches", ActionsCacheJSONConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    let items = JSONArray.push(_ActionsCacheTests.data("first"))
    let both = items.push(_ActionsCacheTests.data("second"))
    let pair = convert(JSONNav(obj.update("actions_caches", both)), "", creds)?
    h.assert_eq[USize](2, pair.results.size())
    h.assert_eq[String]("first", pair.results(0)?.key)
    h.assert_eq[String]("second", pair.results(1)?.key)
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("actions_caches", None)
        obj.update("actions_caches", JSONObject)
        obj.update("actions_caches", items.push(JSONObject)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed cache page to fail conversion")
      end
    end

class \nodoc\ iso _TestActionsCacheResponse is UnitTest
  let _port: String
  let _status: U16

  new iso create(port: String, status: U16) =>
    _port = port
    _status = status

  fun name(): String =>
    if _status == 200 then "actions-caches/malformed"
    else "actions-caches/404"
    end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let responder: _Responder =
      {(request: String): String =>
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let items = JSONArray.push(_ActionsCacheTests.data("one"))
        let body = JSONObject.update("actions_caches", items.push(None)).print()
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
        {()(h, status) =>
          GetRepositoryActionsCaches._apply_at(url, "o", "r", creds)
            .next[None]({(result: (PaginatedList[ActionsCache] |
              req.RequestError)) =>
              match result
              | req.ConversionFailed if status == 200 => None
              | let e: req.UnexpectedStatus if status == 404 =>
                _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
