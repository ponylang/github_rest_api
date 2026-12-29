use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryTopicsTests
  fun page(name: String): String =>
    JSONObject.update("names", JSONArray.push(name)).print()

  fun tests(test: PonyTest) =>
    test(_TestRepositoryTopicsPage)
    test(_TestRepositoryTopicsResponse("51910", 404))
    test(_TestRepositoryTopicsResponse("51911", 200))
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[PaginatedList[String]](
        "repository-topics/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[(PaginatedList[String] | req.RequestError)]
        =>
          GetRepositoryTopics._apply_at("https://x", owner, repo, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[PaginatedList[String]](
      "repository-topics/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[String] | req.RequestError)]
      =>
        GetRepositoryTopics._apply_at("https://bad{", "o", "r", creds)
      } val))
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[PaginatedList[String]](
        "repository-topics/" + name,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[(PaginatedList[String] | req.RequestError)]
        =>
          _RepositoryTopicsTests.via_repo("https://x" + suffix, creds)
        } val))
    end
    for (name, port, oo) in
      [("functional", "51912", false); ("oo", "51913", true)].values()
    do
      test(_TestFollowsNextPage[String](
        "repository-topics/next/" + name,
        port,
        page("one"),
        page("two"),
        "one",
        "two",
        {(item: String): String => item } val,
        {(base: String, creds: req.Credentials)(oo)
          : Promise[(PaginatedList[String] | req.RequestError)]
        =>
          if oo then _RepositoryTopicsTests.via_repo(base, creds)
          else GetRepositoryTopics._apply_at(base, "o", "r", creds)
          end
        } val where authenticated = true))
    end

  fun via_repo(base: String, creds: req.Credentials)
    : Promise[(PaginatedList[String] | req.RequestError)]
  =>
    try
      _WorkflowDispatchTests.repo(base, creds)?.get_topics()
    else
      Promise[(PaginatedList[String] | req.RequestError)]
        .> apply(req.ConversionFailed)
    end

class \nodoc\ _TestRepositoryTopicsPage is UnitTest
  fun name(): String => "repository-topics/page"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject.update("names", JSONArray)
    let convert = _NamedArrayPage[String]("names", _TopicNameConverter)
    let page = convert(JSONNav(obj), "", creds)?
    h.assert_eq[USize](0, page.results.size())
    h.assert_true(page.next_page() is None)
    h.assert_true(page.prev_page() is None)
    let items = JSONArray.push("zeta")
    let names = items.push("alpha").push("middle")
    let topics = convert(JSONNav(obj.update("names", names)), "", creds)?
    h.assert_eq[USize](3, topics.results.size())
    h.assert_eq[String]("zeta", topics.results(0)?)
    h.assert_eq[String]("alpha", topics.results(1)?)
    h.assert_eq[String]("middle", topics.results(2)?)
    let invalid: Array[JSONValue] val =
      [ JSONArray; JSONObject; obj.update("names", None)
        obj.update("names", JSONObject)
        obj.update("names", items.push(JSONObject))
        obj.update("names", items.push(None)) ]
    for bad in invalid.values() do
      try
        convert(JSONNav(bad), "", creds)?
        h.fail("Expected malformed topic page to fail conversion")
      end
    end

class \nodoc\ iso _TestRepositoryTopicsResponse is UnitTest
  let _port: String
  let _status: U16

  new iso create(port: String, status: U16) =>
    _port = port
    _status = status

  fun name(): String =>
    if _status == 200 then "repository-topics/malformed"
    else "repository-topics/404"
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
        let items = JSONArray.push("one")
        let body = JSONObject.update("names", items.push(None)).print()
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
          GetRepositoryTopics._apply_at(url, "o", "r", creds)
            .next[None]({(result: (PaginatedList[String] | req.RequestError)) =>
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
