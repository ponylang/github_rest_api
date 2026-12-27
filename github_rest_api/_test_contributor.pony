use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ContributorTests
  fun repo(base: String, creds: req.Credentials): Repository ? =>
    let data =
      _TestRepositoryJSON("x").update("contributors_url", base + "/mock")
    RepositoryJSONConverter(JSONNav(data), creds)?

  fun tests(test: PonyTest) =>
    test(_TestContributorFields)
    test(_TestFollowsNextPage[Contributor](
      "contributors/pages",
      "50006",
      """[{"type":"User","login":"sam","contributions":3}]""",
      """[{"type":"Anonymous","name":"Pat","contributions":1}]""",
      "User",
      "Anonymous",
      {(c: Contributor): String => c.contributor_type } val,
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        GetRepositoryContributors._apply_at(base, "o", "r", creds, true)
      } val where authenticated = true))
    test(_TestContributorResponse("50007", "empty", 204))
    test(_TestContributorResponse("50008", "empty-linked", 204, true))
    test(_TestContributorResponse("50009", "malformed", 200))
    test(_TestContributorResponse("50010", "missing", 404))
    test(_TestContributorResponse("50011", "ordinary", 204 where plain = true))
    test(_TestInvalidPathSegmentError[PaginatedList[Contributor]](
      "contributors/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        GetRepositoryContributors._apply_at(
          "https://example.invalid", ".", "r", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[Contributor]](
      "contributors/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        GetRepositoryContributors._apply_at(
          "https://example.invalid", "o", "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Contributor]](
      "contributors/template",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        GetRepositoryContributors._apply_at("https://bad{", "o", "r", creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[Contributor]](
      "contributors/query",
      "Expected a contributors URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        try
          _ContributorTests.repo("https://example.invalid?x", creds)?
            .get_contributors()
        else
          Promise[(PaginatedList[Contributor] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[Contributor]](
      "contributors/fragment",
      "Expected a contributors URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        try
          _ContributorTests.repo("https://example.invalid#x", creds)?
            .get_contributors()
        else
          Promise[(PaginatedList[Contributor] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ iso _TestContributorFields is UnitTest
  fun name(): String => "contributors/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let data =
      JSONObject.update("type", "Other").update("contributions", I64(3))
    let account = data.update("login", "sam")
      .update("id", I64(5000000000))
      .update("html_url", "profile")
    let author = data.update("type", "Anonymous")
      .update("name", "Pat")
      .update("email", "pat@example.com")
      .update("contributions", I64(1))
    let list = JSONArray.push(account).push(author)
    let converter =
      PaginatedListJSONConverter[Contributor](ContributorJSONConverter)
    let entries = converter(JSONNav(list), "", creds)?.results
    h.assert_eq[USize](2, entries.size())
    let user = entries(0)?
    h.assert_eq[String]("Other", user.contributor_type)
    h.assert_eq[I64](3, user.contributions)
    h.assert_eq[String]("sam", user.login as String)
    h.assert_eq[I64](5000000000, user.id as I64)
    h.assert_eq[String]("profile", user.html_url as String)
    h.assert_true((user.name is None) and (user.email is None))
    let anon = entries(1)?
    h.assert_eq[String]("Anonymous", anon.contributor_type)
    h.assert_eq[I64](1, anon.contributions)
    h.assert_eq[String]("Pat", anon.name as String)
    h.assert_eq[String]("pat@example.com", anon.email as String)
    h.assert_true((anon.login is None) and (anon.id is None))
    h.assert_true(anon.html_url is None)
    var nulls = data
    for key in ["id"; "login"; "html_url"; "name"; "email"].values() do
      nulls = nulls.update(key, None)
      _reject(h, creds, data.update(key, false))
    end
    let entry = ContributorJSONConverter(JSONNav(nulls), creds)?
    h.assert_true((entry.login is None) and (entry.id is None))
    h.assert_true((entry.name is None) and (entry.email is None))
    h.assert_true(entry.html_url is None)
    for key in ["contributions"; "type"].values() do
      _reject(h, creds, data.remove(key))
      _reject(h, creds, data.update(key, false))
    end

  fun _reject(h: TestHelper, creds: req.Credentials, data: JSONObject) =>
    try
      ContributorJSONConverter(JSONNav(data), creds)?
      h.fail("accepted a malformed contributor")
    end

class \nodoc\ iso _TestContributorResponse is UnitTest
  let _port: String
  let _label: String
  let _status: U16
  let _linked: Bool
  let _plain: Bool

  new iso create(
    port: String,
    case_name: String,
    status: U16,
    linked: Bool = false,
    plain: Bool = false)
  =>
    _port = port
    _label = case_name
    _status = status
    _linked = linked
    _plain = plain

  fun name(): String => "contributors/" + _label

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = _TestToken("ghp_page")?
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let repo = _ContributorTests.repo(url, creds)?
    let status = _status
    let linked = _linked
    let plain = _plain
    let responder: _Responder =
      {(request: String): String =>
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_page\r\n"))
        if linked and request.at("GET /mock ") then
          return "HTTP/1.1 200 OK\r\nLink: <" + url +
            "/again>; rel=\"next\"\r\nContent-Length: 2\r\n\r\n[]"
        end
        if linked then h.assert_true(request.at("GET /again ")) end
        match status
        | 204 => "HTTP/1.1 204 No Content\r\n\r\n"
        | 200 => "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\n[{}]"
        else "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
      } val
    let check =
      {(result: (PaginatedList[Contributor] | req.RequestError)) =>
        match result
        | let page: PaginatedList[Contributor]
          if (status == 204) and not plain
        =>
          h.assert_eq[USize](0, page.results.size())
          h.assert_true(page.prev_page() is None)
          h.assert_true(page.next_page() is None)
        | req.ConversionFailed if status == 200 => None
        | let e: req.UnexpectedStatus if plain or (status == 404) =>
          let body = if plain then "" else "oops" end
          _TestAssertRequestError(h, req.UnexpectedStatus(status, body), e)
        | let e: req.RequestError => h.fail(e.message())
        else h.fail("expected an error")
        end
        h.complete(true)
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, check, linked) =>
          let result =
            if plain then
              _GetPaginatedList[Contributor](
                url + "/mock", ContributorJSONConverter, creds)
            else repo.get_contributors()
            end
          if linked then
            result.next[None](
              {(first: (PaginatedList[Contributor] | req.RequestError)) =>
                try
                  let page = first as PaginatedList[Contributor]
                  let next =
                    page.next_page() as
                      Promise[(PaginatedList[Contributor] | req.RequestError)]
                  next.next[None](
                    {(r: (PaginatedList[Contributor] | req.RequestError)) =>
                      check(r)
                    })
                else
                  h.fail("missing second page")
                  h.complete(false)
                end
              })
          else
            result.next[None](
              {(r: (PaginatedList[Contributor] | req.RequestError)) =>
                check(r)
              })
          end
        } val)
    h.dispose_when_done(listener)
