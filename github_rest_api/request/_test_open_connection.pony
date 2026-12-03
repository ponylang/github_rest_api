use http_client = "http_client"
use "pony_test"
use uri = "uri"

primitive \nodoc\ OpenConnectionTests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestParseRequestURLDefaults)
    test(_TestParseRequestURLPortAndQuery)
    test(_TestParseRequestURLRejectsNonHTTPSScheme)
    test(_TestParseRequestURLRejectsUserinfo)
    test(_TestParseRequestURLHidesUserinfoForEveryReason)
    test(_TestParseRequestURLSchemeCase)
    test(_TestParseRequestURLAcceptsAtOutsideAuthority)
    test(_TestParseRequestURLMixedCaseHost)
    test(_TestParseRequestURLIPv6Literal)
    test(_TestParseRequestURLEmptyPath)
    test(_TestParseRequestURLFragmentExcluded)
    test(_TestParseRequestURLNoAuthorityFails)
    test(_TestParseRequestURLEmptyHostFails)
    test(_TestParseRequestURLUnparseableFails)
    test(_TestParseRequestURLRejectsControlAndWhitespace)

class \nodoc\ iso _TestParseRequestURLDefaults is UnitTest
  fun name(): String => "request/open-connection/defaults"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ _ParseRequestURL("https://api.github.com/repos/a/b")
    | let t: _RequestTarget =>
      h.assert_eq[String]("/repos/a/b", t.request_path)
      h.assert_eq[http_client.Origin](
        http_client.Origin(true, "api.github.com", "443"), t.origin)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
    end

class \nodoc\ iso _TestParseRequestURLPortAndQuery is UnitTest
  fun name(): String => "request/open-connection/port-and-query"

  fun ref apply(h: TestHelper) =>
    let url = "https://api.github.com:8443/issues?state=open&per_page=10"
    match \exhaustive\ _ParseRequestURL(url)
    | let t: _RequestTarget =>
      h.assert_eq[String]("/issues?state=open&per_page=10", t.request_path)
      h.assert_eq[http_client.Origin](
        http_client.Origin(true, "api.github.com", "8443"), t.origin)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
    end

class \nodoc\ iso _TestParseRequestURLRejectsNonHTTPSScheme is UnitTest
  fun name(): String => "request/open-connection/rejects-non-https-scheme"

  fun ref apply(h: TestHelper) =>
    let urls: Array[String] val =
      [ "http://api.github.com:443/x"
        "ftp://api.github.com/x"
        "ws://api.github.com/x"
        "wss://api.github.com/x"
        "httpsx://api.github.com/x"
        "xhttps://api.github.com/x"
        "https+x://api.github.com/x"
        "//api.github.com/x" ]
    for url in urls.values() do
      // Confirm the scheme is the only reason to reject each URL.
      match \exhaustive\ uri.ParseURI(url)
      | let parsed: uri.URI val =>
        match \exhaustive\ parsed.authority
        | let auth: uri.URIAuthority =>
          h.assert_true(auth.host.size() > 0, "Empty host in " + url)
          h.assert_true(auth.userinfo is None, "Userinfo in " + url)
        | None =>
          h.fail("No authority in " + url)
        end
      | let _: uri.URIParseError val =>
        h.fail("ParseURI failed for " + url)
      end
      _AssertInvalidRequestURL(h, url)
    end

class \nodoc\ iso _TestParseRequestURLRejectsUserinfo is UnitTest
  fun name(): String => "request/open-connection/rejects-userinfo"

  fun ref apply(h: TestHelper) =>
    let cases: Array[(String, String)] val =
      [ ("https://api.github.com@evil.example/x", "https://***@evil.example/x")
        ("https://user@api.github.com/x", "https://***@api.github.com/x")
        ("https://user:pass@api.github.com/x", "https://***@api.github.com/x")
        ("https://@api.github.com/x", "https://***@api.github.com/x")
        ("https://a@b@evil.example/x", "https://***@evil.example/x")
        ("https://api.github.com:@evil.example/x", "https://***@evil.example/x")
        ("https://user@[::1]:8443/x", "https://***@[::1]:8443/x")
        ("HTTPS://user@api.github.com/x", "HTTPS://***@api.github.com/x")
        ("https://user:pass@api.github.com/a@b?q=c@d#e@f",
          "https://***@api.github.com/a@b?q=c@d#e@f")
        ("https://user:pass@api.github.com?q=a@b",
          "https://***@api.github.com?q=a@b")
        ("https://user:pass@api.github.com#a@b",
          "https://***@api.github.com#a@b") ]
    for (url, hidden) in cases.values() do
      // Confirm the userinfo is the only reason to reject each URL.
      match \exhaustive\ uri.ParseURI(url)
      | let parsed: uri.URI val =>
        match \exhaustive\ parsed.scheme
        | let scheme: String =>
          h.assert_eq[String]("https", scheme.lower())
        | None =>
          h.fail("No scheme in " + url)
        end
        match \exhaustive\ parsed.authority
        | let auth: uri.URIAuthority =>
          h.assert_true(auth.host.size() > 0, "Empty host in " + url)
          h.assert_false(auth.userinfo is None, "No userinfo in " + url)
        | None =>
          h.fail("No authority in " + url)
        end
      | let _: uri.URIParseError val =>
        h.fail("ParseURI failed for " + url)
      end
      match \exhaustive\ _ParseRequestURL(url)
      | let t: _RequestTarget =>
        h.fail("Expected _InvalidRequestURL for " + url + ", got: " +
          t.origin.string() + t.request_path)
      | let e: _InvalidRequestURL =>
        h.assert_eq[String]("Unable to parse URL: " + hidden, e.message)
      end
    end

class \nodoc\ iso _TestParseRequestURLHidesUserinfoForEveryReason is UnitTest
  """
  Each URL has userinfo and also fails for another reason. The message still
  hides the userinfo.
  """
  fun name(): String =>
    "request/open-connection/hides-userinfo-for-every-reason"

  fun ref apply(h: TestHelper) =>
    let cases: Array[(String, String)] val =
      [ ("http://user:tok@api.github.com/x", "http://***@api.github.com/x")
        ("ftp://user:tok@api.github.com/x", "ftp://***@api.github.com/x")
        ("//user:tok@api.github.com/x", "//***@api.github.com/x")
        ("https://user:tok@api.github.com:99999/x",
          "https://***@api.github.com:99999/x")
        ("https://user:tok@api.github.com/x y",
          "https://***@api.github.com/x y")
        ("https://user:tok@api.github.com/x\n",
          "https://***@api.github.com/x\n") ]
    for (url, hidden) in cases.values() do
      let other_reason =
        _HasControlOrWhitespace(url) or
          match \exhaustive\ uri.ParseURI(url)
          | let parsed: uri.URI val =>
            match \exhaustive\ parsed.scheme
            | let scheme: String => scheme.lower() != "https"
            | None => true
            end
          | let _: uri.URIParseError val => true
          end
      h.assert_true(other_reason, "No reason but userinfo to reject " + url)
      match \exhaustive\ _ParseRequestURL(url)
      | let t: _RequestTarget =>
        h.fail("Expected _InvalidRequestURL for " + url + ", got: " +
          t.origin.string() + t.request_path)
      | let e: _InvalidRequestURL =>
        h.assert_eq[String]("Unable to parse URL: " + hidden, e.message)
      end
    end

class \nodoc\ iso _TestParseRequestURLSchemeCase is UnitTest
  fun name(): String => "request/open-connection/scheme-case"

  fun ref apply(h: TestHelper) =>
    let https_casings = _Casings("https")
    h.assert_eq[USize](32, https_casings.size())
    for scheme in https_casings.values() do
      let url: String val = scheme + "://api.github.com/x"
      match \exhaustive\ _ParseRequestURL(url)
      | let t: _RequestTarget =>
        h.assert_eq[http_client.Origin](
          http_client.Origin(true, "api.github.com", "443"), t.origin)
        h.assert_eq[String]("/x", t.request_path)
      | let e: _InvalidRequestURL =>
        h.fail("Expected _RequestTarget for " + url + ", got: " + e.message)
      end
    end

    for scheme in ["http"; "HTTP"; "hTtP"].values() do
      _AssertInvalidRequestURL(h, scheme + "://api.github.com/x")
    end

primitive \nodoc\ _Casings
  """
  Every upper/lower-case spelling of `word`, which must contain only lowercase
  ASCII letters.
  """
  fun apply(word: String): Array[String] val =>
    recover val
      let out = Array[String]
      let n = word.size()
      var mask: USize = 0
      while mask < (USize(1) << n) do
        let s = String(n)
        var i: USize = 0
        for c in word.values() do
          if ((mask >> i) and 1) == 1 then
            s.push(if (c >= 'a') and (c <= 'z') then c - 32 else c end)
          else
            s.push(c)
          end
          i = i + 1
        end
        out.push(s.clone())
        mask = mask + 1
      end
      out
    end

class \nodoc\ iso _TestParseRequestURLAcceptsAtOutsideAuthority is UnitTest
  fun name(): String => "request/open-connection/accepts-at-outside-authority"

  fun ref apply(h: TestHelper) =>
    let cases: Array[(String, String)] val =
      [ ("https://api.github.com/users/a@b", "/users/a@b")
        ("https://api.github.com/x?q=a@b", "/x?q=a@b") ]
    for (url, expected_path) in cases.values() do
      match \exhaustive\ _ParseRequestURL(url)
      | let t: _RequestTarget =>
        h.assert_eq[String]("api.github.com", t.origin.host)
        h.assert_eq[String](expected_path, t.request_path)
      | let e: _InvalidRequestURL =>
        h.fail("Expected _RequestTarget for " + url + ", got: " + e.message)
      end
    end

primitive \nodoc\ _AssertInvalidRequestURL
  fun apply(h: TestHelper, url: String) =>
    match \exhaustive\ _ParseRequestURL(url)
    | let t: _RequestTarget =>
      h.fail("Expected _InvalidRequestURL for " + url + ", got: " +
        t.origin.string() + t.request_path)
    | let e: _InvalidRequestURL =>
      h.assert_eq[String]("Unable to parse URL: " + url, e.message)
    end

class \nodoc\ iso _TestParseRequestURLMixedCaseHost is UnitTest
  fun name(): String => "request/open-connection/mixed-case-host"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ _ParseRequestURL("https://API.GitHub.com/x")
    | let t: _RequestTarget =>
      h.assert_eq[String]("api.github.com", t.origin.host)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
    end

class \nodoc\ iso _TestParseRequestURLIPv6Literal is UnitTest
  fun name(): String => "request/open-connection/ipv6-literal"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ _ParseRequestURL("https://[::1]:8443/repos/a/b")
    | let t: _RequestTarget =>
      h.assert_eq[String]("::1", t.origin.host)
      h.assert_eq[String]("8443", t.origin.port)
      h.assert_eq[String]("/repos/a/b", t.request_path)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
    end

class \nodoc\ iso _TestParseRequestURLEmptyPath is UnitTest
  fun name(): String => "request/open-connection/empty-path"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ _ParseRequestURL("https://api.github.com")
    | let t: _RequestTarget =>
      h.assert_eq[String]("/", t.request_path)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
    end

    match \exhaustive\ _ParseRequestURL("https://api.github.com?per_page=10")
    | let t: _RequestTarget =>
      h.assert_eq[String]("/?per_page=10", t.request_path)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
    end

class \nodoc\ iso _TestParseRequestURLFragmentExcluded is UnitTest
  fun name(): String => "request/open-connection/fragment-excluded"

  fun ref apply(h: TestHelper) =>
    let url = "https://api.github.com/repos/a/b?k=v#section"
    match \exhaustive\ _ParseRequestURL(url)
    | let t: _RequestTarget =>
      h.assert_eq[String]("/repos/a/b?k=v", t.request_path)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
    end

class \nodoc\ iso _TestParseRequestURLNoAuthorityFails is UnitTest
  fun name(): String => "request/open-connection/no-authority-fails"

  fun ref apply(h: TestHelper) =>
    for url in ["/no-authority"; ""; "https:path"].values() do
      match \exhaustive\ _ParseRequestURL(url)
      | let t: _RequestTarget =>
        h.fail("Expected _InvalidRequestURL, got host: " + t.origin.host)
      | let e: _InvalidRequestURL =>
        h.assert_eq[String]("Unable to parse URL: " + url, e.message)
      end
    end

class \nodoc\ iso _TestParseRequestURLEmptyHostFails is UnitTest
  fun name(): String => "request/open-connection/empty-host-fails"

  fun ref apply(h: TestHelper) =>
    for url in ["https:///repos/a/b"; "https://:8443/repos/a/b"].values() do
      match \exhaustive\ _ParseRequestURL(url)
      | let t: _RequestTarget =>
        h.fail("Expected _InvalidRequestURL, got host: " + t.origin.host)
      | let e: _InvalidRequestURL =>
        h.assert_eq[String]("Unable to parse URL: " + url, e.message)
      end
    end

class \nodoc\ iso _TestParseRequestURLUnparseableFails is UnitTest
  fun name(): String => "request/open-connection/unparseable-fails"

  fun ref apply(h: TestHelper) =>
    let url = "https://api.github.com:99999/x"
    h.assert_true(uri.ParseURI(url) is uri.InvalidPort)
    match \exhaustive\ _ParseRequestURL(url)
    | let t: _RequestTarget =>
      h.fail("Expected _InvalidRequestURL, got host: " + t.origin.host)
    | let e: _InvalidRequestURL =>
      h.assert_eq[String]("Unable to parse URL: " + url, e.message)
    end

class \nodoc\ iso _TestParseRequestURLRejectsControlAndWhitespace is UnitTest
  fun name(): String =>
    "request/open-connection/rejects-control-and-whitespace"

  fun ref apply(h: TestHelper) =>
    var b: U8 = 0x00
    while b <= 0x20 do
      _assert_rejected_in_all_positions(h, b)
      b = b + 1
    end
    _assert_rejected_in_all_positions(h, 0x7F)

    let injected_urls: Array[String] val =
      [ "https://api.github.com/repos/a/b HTTP/1.1"
        "https://api.github.com/a\r\nX-Injected: 1"
        "https://api.github.com/a\tb"
        "https://api.github.com/x "
        "https://api.github.com/x\n" ]
    for url in injected_urls.values() do
      _assert_rejected(h, url)
    end

    for ok in [as U8: 0x21; 0x7E; 0x80].values() do
      _assert_accepted_in_all_positions(h, ok)
    end

  fun _assert_rejected_in_all_positions(h: TestHelper, byte: U8) =>
    let ch: String val = recover val String .> push(byte) end
    let urls: Array[String] val =
      [ "https://api" + ch + ".github.com/x"
        "https://api.github.com/a" + ch + "b"
        "https://api.github.com/x?k=" + ch
        "https://api.github.com/x#f" + ch ]
    for url in urls.values() do
      _assert_rejected(h, url)
    end

  fun _assert_rejected(h: TestHelper, url: String) =>
    match \exhaustive\ _ParseRequestURL(url)
    | let t: _RequestTarget =>
      h.fail("Expected _InvalidRequestURL for " + url + ", got: " +
        t.origin.host + t.request_path)
    | let e: _InvalidRequestURL =>
      h.assert_eq[String]("Unable to parse URL: " + url, e.message)
    end

  fun _assert_accepted_in_all_positions(h: TestHelper, byte: U8) =>
    let ch: String val = recover val String .> push(byte) end
    let urls: Array[(String, String, String)] val =
      [ ("https://api" + ch + ".github.com/x",
          "api" + ch + ".github.com",
          "/x")
        ("https://api.github.com/a" + ch + "b",
          "api.github.com",
          "/a" + ch + "b")
        ("https://api.github.com/x?k=" + ch,
          "api.github.com",
          "/x?k=" + ch)
        ("https://api.github.com/x#f" + ch,
          "api.github.com",
          "/x") ]
    for (url, expected_host, expected_path) in urls.values() do
      match \exhaustive\ _ParseRequestURL(url)
      | let t: _RequestTarget =>
        h.assert_eq[String](expected_host, t.origin.host)
        h.assert_eq[String](expected_path, t.request_path)
      | let e: _InvalidRequestURL =>
        h.fail("Expected _RequestTarget for byte " + byte.string() +
          ", got error: " + e.message)
      end
    end
