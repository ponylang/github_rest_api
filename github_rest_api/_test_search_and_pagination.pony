use "json"
use "net"
use "promises"
use "pony_test"
use req = "request"

class \nodoc\ _TestSearchConverterExtractsLinks is UnitTest
  fun name(): String => "search-pagination/search-converter/extracts-links"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48235"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)
    let items_arr = JSONArray
      .push(JSONObject.update("value", "a"))
      .push(JSONObject.update("value", "b"))
    let envelope = JSONObject
      .update("total_count", I64(10))
      .update("incomplete_results", true)
      .update("items", items_arr)
    let link: String val =
      "<" + _TestURL(host, port, "/prev?page=1") + ">; rel=\"prev\", " +
        "<" + _TestURL(host, port, "/next?page=3") + ">; rel=\"next\""

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        _TestRequestLineResponder(),
        {()(h, creds, converter, envelope, link) =>
          let sr =
            try
              converter(JSONNav(envelope), link, creds)?
            else
              h.fail("Converter raised an error")
              h.complete(false)
              return
            end
          h.assert_eq[I64](10, sr.total_count)
          h.assert_true(sr.incomplete_results)
          try
            h.assert_eq[USize](2, sr.items.size())
            h.assert_eq[String]("a", sr.items(0)?)
            h.assert_eq[String]("b", sr.items(1)?)
          else
            h.fail("Failed to access items")
          end
          match \exhaustive\ sr.next_page()
          | let next: Promise[(SearchResults[String] | req.RequestError)] =>
            next.next[None](
              {(result: (SearchResults[String] | req.RequestError))(h, sr) =>
                if _TestCheck418Body[SearchResults[String]](
                  h, result, "GET /next?page=3 HTTP/1.1")
                then
                  match \exhaustive\ sr.prev_page()
                  | let prev:
                    Promise[(SearchResults[String] | req.RequestError)]
                  =>
                    prev.next[None](
                      {(prev_result:
                        (SearchResults[String] | req.RequestError))
                      =>
                        if _TestCheck418Body[SearchResults[String]](
                          h, prev_result, "GET /prev?page=1 HTTP/1.1")
                        then
                          h.complete(true)
                        end
                      })
                  | None =>
                    h.fail("prev_page should not be None")
                    h.complete(false)
                  end
                end
              })
          | None =>
            h.fail("next_page should not be None")
            h.complete(false)
          end
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestSearchConverterNoLinks is UnitTest
  fun name(): String => "search-pagination/search-converter/no-links"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)
    let items_arr = JSONArray
      .push(JSONObject.update("value", "x"))
    let envelope = JSONObject
      .update("total_count", I64(1))
      .update("incomplete_results", false)
      .update("items", items_arr)
    try
      let sr = converter(JSONNav(envelope), "", creds)?
      h.assert_eq[USize](1, sr.items.size())
      h.assert_eq[String]("x", sr.items(0)?)
      h.assert_true(
        sr.next_page() is None,
        "next_page should be None")
      h.assert_true(
        sr.prev_page() is None,
        "prev_page should be None")
      h.complete(true)
    else
      h.fail("Converter raised an error")
      h.complete(false)
    end

class \nodoc\ _TestListConverterExtractsLinks is UnitTest
  fun name(): String => "search-pagination/list-converter/extracts-links"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48236"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)
    let arr = JSONArray
      .push(JSONObject.update("value", "p"))
      .push(JSONObject.update("value", "q"))
    let link: String val =
      "<" + _TestURL(host, port, "/prev?page=1") + ">; rel=\"prev\", " +
        "<" + _TestURL(host, port, "/next?page=3") + ">; rel=\"next\""

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        _TestRequestLineResponder(),
        {()(h, creds, converter, arr, link) =>
          let pl =
            try
              converter(JSONNav(arr), link, creds)?
            else
              h.fail("Converter raised an error")
              h.complete(false)
              return
            end
          try
            h.assert_eq[USize](2, pl.results.size())
            h.assert_eq[String]("p", pl.results(0)?)
            h.assert_eq[String]("q", pl.results(1)?)
          else
            h.fail("Failed to access items")
          end
          match \exhaustive\ pl.next_page()
          | let next: Promise[(PaginatedList[String] | req.RequestError)] =>
            next.next[None](
              {(result: (PaginatedList[String] | req.RequestError))(h, pl) =>
                if _TestCheck418Body[PaginatedList[String]](
                  h, result, "GET /next?page=3 HTTP/1.1")
                then
                  match \exhaustive\ pl.prev_page()
                  | let prev:
                    Promise[(PaginatedList[String] | req.RequestError)]
                  =>
                    prev.next[None](
                      {(prev_result:
                        (PaginatedList[String] | req.RequestError))
                      =>
                        if _TestCheck418Body[PaginatedList[String]](
                          h, prev_result, "GET /prev?page=1 HTTP/1.1")
                        then
                          h.complete(true)
                        end
                      })
                  | None =>
                    h.fail("prev_page should not be None")
                    h.complete(false)
                  end
                end
              })
          | None =>
            h.fail("next_page should not be None")
            h.complete(false)
          end
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestListConverterNoLinks is UnitTest
  fun name(): String => "search-pagination/list-converter/no-links"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)
    let arr = JSONArray
      .push(JSONObject.update("value", "z"))
    try
      let pl = converter(JSONNav(arr), "", creds)?
      h.assert_eq[USize](1, pl.results.size())
      h.assert_eq[String]("z", pl.results(0)?)
      h.assert_true(
        pl.next_page() is None,
        "next_page should be None")
      h.assert_true(
        pl.prev_page() is None,
        "prev_page should be None")
      h.complete(true)
    else
      h.fail("Converter raised an error")
      h.complete(false)
    end

class \nodoc\ _TestSearchNextPageFollowsLink is UnitTest
  fun name(): String =>
    "search-pagination/search/next-page-follows-link"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48115"
    let page1_url = _TestURL(host, port, "/page1")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)

    let p =
      Promise[(SearchResults[String] | req.RequestError)]
    p.next[None](
      {(result:
        (SearchResults[String] | req.RequestError))
        (h, creds, converter)
      =>
        match \exhaustive\ result
        | let sr: SearchResults[String] =>
          try
            h.assert_eq[USize](1, sr.items.size())
            h.assert_eq[String]("a", sr.items(0)?)
            h.assert_eq[I64](3, sr.total_count)
          else
            h.fail("Failed to access page 1 items")
            h.complete(false)
            return
          end
          match \exhaustive\ sr.next_page()
          | let p2:
            Promise[
              (SearchResults[String] | req.RequestError)]
          =>
            p2.next[None](
              {(result2:
                (SearchResults[String] |
                  req.RequestError))(h)
              =>
                match \exhaustive\ result2
                | let sr2: SearchResults[String] =>
                  try
                    h.assert_eq[USize](
                      1, sr2.items.size())
                    h.assert_eq[String](
                      "b", sr2.items(0)?)
                    h.assert_true(
                      sr2.next_page() is None,
                      "page 2 next_page should " +
                        "be None")
                    h.complete(true)
                  else
                    h.fail(
                      "Failed to access page 2 items")
                    h.complete(false)
                  end
                | let e: req.RequestError =>
                  h.fail(
                    "Page 2 error: " + e.message)
                  h.complete(false)
                end
              })
          | None =>
            h.fail(
              "next_page() returned None on page 1")
            h.complete(false)
          end
        | let e: req.RequestError =>
          h.fail("Page 1 error: " + e.message)
          h.complete(false)
        end
      })

    let page2_link = _TestURL(host, port, "/page2")
    let responder: _Responder =
      {(request: String)(page2_link): String =>
        if request.contains("GET /page2") then
          let body =
            "{\"total_count\":3," +
              "\"incomplete_results\":false," +
              "\"items\":[{\"value\":\"b\"}]}"
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          let body =
            "{\"total_count\":3," +
              "\"incomplete_results\":false," +
              "\"items\":[{\"value\":\"a\"}]}"
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "Link: <" + page2_link +
            ">; rel=\"next\"\r\n" +
            "\r\n" +
            body
        end
      } val

    let receiver =
      SearchResultReceiver[String](creds, p, converter)
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, page1_url, receiver) =>
          req.LinkedJSONRequester(
            creds, page1_url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestSearchPrevPageFollowsLink is UnitTest
  fun name(): String =>
    "search-pagination/search/prev-page-follows-link"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48116"
    let page2_url = _TestURL(host, port, "/page2")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)

    let p =
      Promise[(SearchResults[String] | req.RequestError)]
    p.next[None](
      {(result:
        (SearchResults[String] | req.RequestError))
        (h, creds, converter)
      =>
        match \exhaustive\ result
        | let sr: SearchResults[String] =>
          try
            h.assert_eq[USize](1, sr.items.size())
            h.assert_eq[String]("b", sr.items(0)?)
          else
            h.fail("Failed to access page 2 items")
            h.complete(false)
            return
          end
          match \exhaustive\ sr.prev_page()
          | let p1:
            Promise[
              (SearchResults[String] | req.RequestError)]
          =>
            p1.next[None](
              {(result2:
                (SearchResults[String] |
                  req.RequestError))(h)
              =>
                match \exhaustive\ result2
                | let sr2: SearchResults[String] =>
                  try
                    h.assert_eq[USize](
                      1, sr2.items.size())
                    h.assert_eq[String](
                      "a", sr2.items(0)?)
                    h.assert_true(
                      sr2.prev_page() is None,
                      "page 1 prev_page should " +
                        "be None")
                    h.complete(true)
                  else
                    h.fail(
                      "Failed to access page 1 items")
                    h.complete(false)
                  end
                | let e: req.RequestError =>
                  h.fail(
                    "Page 1 error: " + e.message)
                  h.complete(false)
                end
              })
          | None =>
            h.fail(
              "prev_page() returned None on page 2")
            h.complete(false)
          end
        | let e: req.RequestError =>
          h.fail("Page 2 error: " + e.message)
          h.complete(false)
        end
      })

    let page1_link = _TestURL(host, port, "/page1")
    let responder: _Responder =
      {(request: String)(page1_link): String =>
        if request.contains("GET /page1") then
          let body =
            "{\"total_count\":3," +
              "\"incomplete_results\":false," +
              "\"items\":[{\"value\":\"a\"}]}"
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          let body =
            "{\"total_count\":3," +
              "\"incomplete_results\":false," +
              "\"items\":[{\"value\":\"b\"}]}"
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "Link: <" + page1_link +
            ">; rel=\"prev\"\r\n" +
            "\r\n" +
            body
        end
      } val

    let receiver =
      SearchResultReceiver[String](creds, p, converter)
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, page2_url, receiver) =>
          req.LinkedJSONRequester(
            creds, page2_url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestListNextPageFollowsLink is UnitTest
  fun name(): String =>
    "search-pagination/list/next-page-follows-link"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48117"
    let page1_url = _TestURL(host, port, "/page1")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)

    let p =
      Promise[(PaginatedList[String] | req.RequestError)]
    p.next[None](
      {(result:
        (PaginatedList[String] | req.RequestError))
        (h, creds, converter)
      =>
        match \exhaustive\ result
        | let pl: PaginatedList[String] =>
          try
            h.assert_eq[USize](1, pl.results.size())
            h.assert_eq[String]("x", pl.results(0)?)
          else
            h.fail(
              "Failed to access page 1 results")
            h.complete(false)
            return
          end
          match \exhaustive\ pl.next_page()
          | let p2:
            Promise[
              (PaginatedList[String] |
                req.RequestError)]
          =>
            p2.next[None](
              {(result2:
                (PaginatedList[String] |
                  req.RequestError))(h)
              =>
                match \exhaustive\ result2
                | let pl2: PaginatedList[String] =>
                  try
                    h.assert_eq[USize](
                      1, pl2.results.size())
                    h.assert_eq[String](
                      "y", pl2.results(0)?)
                    h.assert_true(
                      pl2.next_page() is None,
                      "page 2 next_page should " +
                        "be None")
                    h.complete(true)
                  else
                    h.fail(
                      "Failed to access " +
                        "page 2 results")
                    h.complete(false)
                  end
                | let e: req.RequestError =>
                  h.fail(
                    "Page 2 error: " + e.message)
                  h.complete(false)
                end
              })
          | None =>
            h.fail(
              "next_page() returned None on page 1")
            h.complete(false)
          end
        | let e: req.RequestError =>
          h.fail("Page 1 error: " + e.message)
          h.complete(false)
        end
      })

    let page2_link = _TestURL(host, port, "/page2")
    let responder: _Responder =
      {(request: String)(page2_link): String =>
        if request.contains("GET /page2") then
          let body = """[{"value":"y"}]"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          let body = """[{"value":"x"}]"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "Link: <" + page2_link +
            ">; rel=\"next\"\r\n" +
            "\r\n" +
            body
        end
      } val

    let receiver =
      PaginatedResultReceiver[String](
        creds, p, converter)
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, page1_url, receiver) =>
          req.LinkedJSONRequester(
            creds, page1_url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestListPrevPageFollowsLink is UnitTest
  fun name(): String =>
    "search-pagination/list/prev-page-follows-link"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48118"
    let page2_url = _TestURL(host, port, "/page2")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where ssl_ctx' = sslctx)
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)

    let p =
      Promise[(PaginatedList[String] | req.RequestError)]
    p.next[None](
      {(result:
        (PaginatedList[String] | req.RequestError))
        (h, creds, converter)
      =>
        match \exhaustive\ result
        | let pl: PaginatedList[String] =>
          try
            h.assert_eq[USize](1, pl.results.size())
            h.assert_eq[String]("y", pl.results(0)?)
          else
            h.fail(
              "Failed to access page 2 results")
            h.complete(false)
            return
          end
          match \exhaustive\ pl.prev_page()
          | let p1:
            Promise[
              (PaginatedList[String] |
                req.RequestError)]
          =>
            p1.next[None](
              {(result2:
                (PaginatedList[String] |
                  req.RequestError))(h)
              =>
                match \exhaustive\ result2
                | let pl2: PaginatedList[String] =>
                  try
                    h.assert_eq[USize](
                      1, pl2.results.size())
                    h.assert_eq[String](
                      "x", pl2.results(0)?)
                    h.assert_true(
                      pl2.prev_page() is None,
                      "page 1 prev_page should " +
                        "be None")
                    h.complete(true)
                  else
                    h.fail(
                      "Failed to access " +
                        "page 1 results")
                    h.complete(false)
                  end
                | let e: req.RequestError =>
                  h.fail(
                    "Page 1 error: " + e.message)
                  h.complete(false)
                end
              })
          | None =>
            h.fail(
              "prev_page() returned None on page 2")
            h.complete(false)
          end
        | let e: req.RequestError =>
          h.fail("Page 2 error: " + e.message)
          h.complete(false)
        end
      })

    let page1_link = _TestURL(host, port, "/page1")
    let responder: _Responder =
      {(request: String)(page1_link): String =>
        if request.contains("GET /page1") then
          let body = """[{"value":"x"}]"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          let body = """[{"value":"y"}]"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " +
            body.size().string() + "\r\n" +
            "Link: <" + page1_link +
            ">; rel=\"prev\"\r\n" +
            "\r\n" +
            body
        end
      } val

    let receiver =
      PaginatedResultReceiver[String](
        creds, p, converter)
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, page2_url, receiver) =>
          req.LinkedJSONRequester(
            creds, page2_url, receiver)
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TestBearerResponder
  """
  Answers every request with status 418. The body is `bearer` when the
  request carries `authorization: Bearer <token>`, and `none` otherwise.
  """
  fun apply(token: String): _Responder =>
    let header: String val = "\r\nauthorization: Bearer " + token + "\r\n"
    {(request: String)(header): String =>
      let body =
        if request.contains(header) then
          "bearer"
        else
          "none"
        end
      "HTTP/1.1 418 I'm a teapot\r\n" +
        "Content-Length: " + body.size().string() + "\r\n" +
        "\r\n" +
        body
    } val

class \nodoc\ _TestListConverterPageUsesApplyCredentials is UnitTest
  """
  The page that `apply` builds fetches its next page with the credentials
  passed to `apply`.
  """
  fun name(): String =>
    "search-pagination/list-converter/page-uses-apply-credentials"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48237"
    let token = "ghp_page_token"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root),
        _TestToken(token)?
        where ssl_ctx' = sslctx)
    let converter =
      PaginatedListJSONConverter[String](_TestStringConverter)
    let arr = JSONArray.push(JSONObject.update("value", "p"))
    let link: String val =
      "<" + _TestURL(_TestHost(), port, "/next") + ">; rel=\"next\""

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        _TestBearerResponder(token),
        {()(h, creds, converter, arr, link) =>
          let pl =
            try
              converter(JSONNav(arr), link, creds)?
            else
              h.fail("Converter raised an error")
              h.complete(false)
              return
            end
          match \exhaustive\ pl.next_page()
          | let next: Promise[(PaginatedList[String] | req.RequestError)] =>
            next.next[None](
              {(result: (PaginatedList[String] | req.RequestError)) =>
                if _TestCheck418Body[PaginatedList[String]](
                  h, result, "bearer")
                then
                  h.complete(true)
                end
              })
          | None =>
            h.fail("next_page should not be None")
            h.complete(false)
          end
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestSearchConverterPageUsesApplyCredentials is UnitTest
  """
  The page that `apply` builds fetches its next page with the credentials
  passed to `apply`.
  """
  fun name(): String =>
    "search-pagination/search-converter/page-uses-apply-credentials"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48238"
    let token = "ghp_page_token"
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root),
        _TestToken(token)?
        where ssl_ctx' = sslctx)
    let converter =
      PaginatedSearchJSONConverter[String](_TestStringConverter)
    let envelope = JSONObject
      .update("total_count", I64(1))
      .update("incomplete_results", false)
      .update("items", JSONArray.push(JSONObject.update("value", "a")))
    let link: String val =
      "<" + _TestURL(_TestHost(), port, "/next") + ">; rel=\"next\""

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        _TestBearerResponder(token),
        {()(h, creds, converter, envelope, link) =>
          let sr =
            try
              converter(JSONNav(envelope), link, creds)?
            else
              h.fail("Converter raised an error")
              h.complete(false)
              return
            end
          match \exhaustive\ sr.next_page()
          | let next: Promise[(SearchResults[String] | req.RequestError)] =>
            next.next[None](
              {(result: (SearchResults[String] | req.RequestError)) =>
                if _TestCheck418Body[SearchResults[String]](
                  h, result, "bearer")
                then
                  h.complete(true)
                end
              })
          | None =>
            h.fail("next_page should not be None")
            h.complete(false)
          end
        } val)
    h.dispose_when_done(listener)
