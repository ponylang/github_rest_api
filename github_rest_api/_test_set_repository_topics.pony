use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _SetRepositoryTopicsTests
  fun tests(test: PonyTest) =>
    test(_TestSetRepositoryTopicsJSON)
    test(_TestSetRepositoryTopicsResponse(
      "names", "51926", 200, """{"names":["m","z","a"]}"""))
    test(_TestSetRepositoryTopicsResponse(
      "empty", "51927", 200, """{"names":[]}""" where oo = true))
    test(_TestSetRepositoryTopicsResponse(
      "malformed", "51928", 200, """{"names":["z",null]}"""))
    test(_TestSetRepositoryTopicsResponse("404", "51929", 404, "missing"))
    test(_TestSetRepositoryTopicsResponse(
      "422", "51930", 422, "invalid" where oo = true))
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[Array[String] val](
        "set-repository-topics/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[RepositoryTopicsOrError]
        =>
          SetRepositoryTopics._apply_at(
            "https://x", owner, repo, ["one"], creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[Array[String] val](
      "set-repository-topics/template",
      {(creds: req.Credentials)
        : Promise[RepositoryTopicsOrError]
      =>
        SetRepositoryTopics._apply_at("https://bad{", "o", "r", ["one"], creds)
      } val))
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[Array[String] val](
        "set-repository-topics/" + name,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix)
          : Promise[RepositoryTopicsOrError]
        =>
          _SetRepositoryTopicsTests.via_repo(
            "https://x" + suffix, creds, ["one"])
        } val))
    end

  fun via_repo(base: String, creds: req.Credentials, names: Array[String] val)
    : Promise[RepositoryTopicsOrError]
  =>
    try
      _WorkflowDispatchTests.repo(base, creds)?.set_topics(names)
    else
      Promise[RepositoryTopicsOrError] .> apply(req.ConversionFailed)
    end

class \nodoc\ _TestSetRepositoryTopicsJSON is UnitTest
  fun name(): String => "set-repository-topics/json"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    let obj = JSONObject
    let invalid: Array[JSONValue] val =
      [ JSONArray; obj; obj.update("names", None)
        obj.update("names", "one")
        obj.update("names", JSONArray.push("one").push(JSONObject)) ]
    for bad in invalid.values() do
      try
        _RepositoryTopicsJSON(JSONNav(bad), creds)?
        h.fail("Expected malformed topics to fail conversion")
      end
    end

class \nodoc\ iso _TestSetRepositoryTopicsResponse is UnitTest
  let _case: String
  let _port: String
  let _status: U16
  let _body: String
  let _oo: Bool

  new iso create(
    case': String,
    port: String,
    status: U16,
    body: String,
    oo: Bool = false)
  =>
    _case = case'
    _port = port
    _status = status
    _body = body
    _oo = oo

  fun name(): String => "set-repository-topics/" + _case

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let body = _body
    let scenario = _case
    let oo = _oo
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 " + status.string() + " Response\r\nContent-Length: " +
          body.size().string() + "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, scenario, status, body, oo) =>
          let names: Array[String] val =
            if scenario == "empty" then recover val Array[String] end
            else ["Z"; "A"; "M"]
            end
          let p =
            if oo then _SetRepositoryTopicsTests.via_repo(url, creds, names)
            else SetRepositoryTopics._apply_at(url, "o", "r", names, creds)
            end
          p.next[None]({(result: RepositoryTopicsOrError) =>
            match result
            | let topics: Array[String] val if scenario == "names" =>
              h.assert_array_eq[String](["m"; "z"; "a"], topics)
            | let topics: Array[String] val if scenario == "empty" =>
              h.assert_eq[USize](0, topics.size())
            | req.ConversionFailed if scenario == "malformed" => None
            | let e: req.RequestError if status != 200 =>
              _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("Unexpected topic replacement result")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
