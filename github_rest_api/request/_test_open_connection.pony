use http_client = "http_client"
use "pony_test"
use uri = "uri"

primitive \nodoc\ OpenConnectionTests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestParseRequestURLDefaults)
    test(_TestParseRequestURLPortAndQuery)
    test(_TestParseRequestURLNonHTTPSUsesTLSOrigin)
    test(_TestParseRequestURLMixedCaseHost)
    test(_TestParseRequestURLIPv6Literal)
    test(_TestParseRequestURLEmptyPath)
    test(_TestParseRequestURLFragmentExcluded)
    test(_TestParseRequestURLRelativeFails)
    test(_TestParseRequestURLEmptyHostFails)
    test(_TestParseRequestURLUnparseableFails)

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

class \nodoc\ iso _TestParseRequestURLNonHTTPSUsesTLSOrigin is UnitTest
  fun name(): String => "request/open-connection/non-https-uses-tls-origin"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ _ParseRequestURL("http://api.github.com/x")
    | let t: _RequestTarget =>
      h.assert_eq[http_client.Origin](
        http_client.Origin(true, "api.github.com", "443"), t.origin)
    | let e: _InvalidRequestURL =>
      h.fail("Expected _RequestTarget, got error: " + e.message)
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

class \nodoc\ iso _TestParseRequestURLRelativeFails is UnitTest
  fun name(): String => "request/open-connection/relative-fails"

  fun ref apply(h: TestHelper) =>
    for url in ["/no-authority"; ""].values() do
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
