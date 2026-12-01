use http_client = "http_client"
use "pony_test"
use uri = "uri"

actor \nodoc\ RedirectOriginTests is TestList
  new create(env: Env) =>
    PonyTest(env, this)

  new make() =>
    None

  fun tag tests(test: PonyTest) =>
    test(_TestConnectionOriginIsAlwaysTLS)
    test(_TestCrossOriginRedirectDecision)

primitive \nodoc\ _TestAuthority
  fun apply(url: String): uri.URIAuthority ? =>
    match \exhaustive\ uri.ParseURI(url)
    | let parsed: uri.URI val => parsed.authority as uri.URIAuthority
    | let _: uri.URIParseError val => error
    end

primitive \nodoc\ _TestIsCrossOrigin
  fun apply(origin: http_client.Origin, location: String): Bool =>
    _CrossOriginRedirect(origin, location) isnt None

class \nodoc\ _TestConnectionOriginIsAlwaysTLS is UnitTest
  fun name(): String => "request/redirect-origin/connection-origin"

  fun ref apply(h: TestHelper) ? =>
    h.assert_eq[http_client.Origin](
      http_client.Origin(true, "api.github.com", "443"),
      _ConnectionOrigin(_TestAuthority("http://api.github.com/x")?))
    h.assert_eq[http_client.Origin](
      http_client.Origin(true, "api.github.com", "8443"),
      _ConnectionOrigin(_TestAuthority("https://api.github.com:8443/x")?))

class \nodoc\ _TestCrossOriginRedirectDecision is UnitTest
  fun name(): String => "request/redirect-origin/cross-origin-decision"

  fun ref apply(h: TestHelper) ? =>
    let origin = _ConnectionOrigin(_TestAuthority("https://api.github.com/x")?)
    // Same origin.
    h.assert_false(_TestIsCrossOrigin(origin, "https://api.github.com/y"))
    // An explicit default port is the same origin.
    h.assert_false(_TestIsCrossOrigin(origin, "https://api.github.com:443/y"))
    // Host case doesn't matter.
    h.assert_false(_TestIsCrossOrigin(origin, "https://API.GitHub.com/y"))
    // A different host or port is a different origin, and the result names it.
    match \exhaustive\ _CrossOriginRedirect(origin, "https://evil.example/y")
    | let target: http_client.Origin =>
      h.assert_eq[http_client.Origin](
        http_client.Origin(true, "evil.example", "443"), target)
    | None => h.fail("https://evil.example/y should be a different origin")
    end
    h.assert_true(_TestIsCrossOrigin(origin, "https://api.github.com:8443/y"))
    // A different scheme alone is a different origin.
    h.assert_true(_TestIsCrossOrigin(origin, "http://api.github.com:443/y"))
    // A Location with an authority and no scheme is not https, so it is a
    // different origin even for the same host.
    h.assert_true(_TestIsCrossOrigin(origin, "//api.github.com/y"))
    // The host is what follows the userinfo.
    h.assert_true(
      _TestIsCrossOrigin(origin, "https://api.github.com@evil.example/y"))
    // A Location with no authority is not a cross-origin redirect.
    h.assert_false(_TestIsCrossOrigin(origin, "/y"))
    // Neither is one that doesn't parse.
    let unparseable = "https://evil.example:99999/y"
    h.assert_true(uri.ParseURI(unparseable) is uri.InvalidPort)
    h.assert_false(_TestIsCrossOrigin(origin, unparseable))
    // A connection made for an http URL is still TLS on port 443, so an https
    // Location for the same host is the same origin.
    let from_http =
      _ConnectionOrigin(_TestAuthority("http://api.github.com/x")?)
    h.assert_false(_TestIsCrossOrigin(from_http, "https://api.github.com/y"))
