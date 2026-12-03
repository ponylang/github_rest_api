use http_client = "http_client"
use "pony_test"
use uri = "uri"

actor \nodoc\ RedirectOriginTests is TestList
  new create(env: Env) =>
    PonyTest(env, this)

  new make() =>
    None

  fun tag tests(test: PonyTest) =>
    test(_TestConnectionOrigin)
    test(_TestShouldFollowRedirect)
    test(_TestResolveRedirectSameOriginAndRelative)
    test(_TestResolveRedirectCrossOriginAndInvalid)
    test(_TestResolveRedirectHopBudget)
    test(_TestResolveRedirectFollowedURLParses)
    test(_TestResolveRedirectRelativeProperty)
    test(_TestResolveRedirectCrossOriginPortProperty)

primitive \nodoc\ _TestAuthority
  fun apply(url: String): uri.URIAuthority ? =>
    match \exhaustive\ uri.ParseURI(url)
    | let parsed: uri.URI val => parsed.authority as uri.URIAuthority
    | let _: uri.URIParseError val => error
    end

primitive \nodoc\ _AssertFollow
  fun apply(
    h: TestHelper,
    result: (_FollowRedirect | _RedirectRefused),
    expected_url: String,
    expected_remaining: USize)
  =>
    match \exhaustive\ result
    | let next: _FollowRedirect =>
      h.assert_eq[String](expected_url, next.url)
      h.assert_eq[USize](expected_remaining, next.remaining)
    | let err: _RedirectRefused =>
      h.fail("Expected _FollowRedirect, got refusal: " + err.message)
    end

primitive \nodoc\ _AssertRefused
  fun apply(
    h: TestHelper,
    result: (_FollowRedirect | _RedirectRefused),
    expected_message: String)
  =>
    match \exhaustive\ result
    | let next: _FollowRedirect =>
      h.fail("Expected _RedirectRefused, got follow: " + next.url)
    | let err: _RedirectRefused =>
      h.assert_eq[String](expected_message, err.message)
    end

class \nodoc\ iso _TestConnectionOrigin is UnitTest
  fun name(): String => "request/redirect-origin/connection-origin"

  fun ref apply(h: TestHelper) ? =>
    h.assert_eq[http_client.Origin](
      http_client.Origin(true, "api.github.com", "443"),
      _ConnectionOrigin(_TestAuthority("https://api.github.com/x")?))
    h.assert_eq[http_client.Origin](
      http_client.Origin(true, "api.github.com", "8443"),
      _ConnectionOrigin(_TestAuthority("https://api.github.com:8443/x")?))

class \nodoc\ iso _TestShouldFollowRedirect is UnitTest
  fun name(): String => "request/redirect-origin/should-follow-redirect"

  fun ref apply(h: TestHelper) =>
    let write_methods: Array[http_client.Method] val =
      [http_client.POST; http_client.PATCH; http_client.DELETE; http_client.PUT]
    var status: U16 = 100
    while status < 600 do
      let expected_get =
        (status == 301) or (status == 302) or
          (status == 307) or (status == 308)
      h.assert_eq[Bool](
        expected_get,
        _ShouldFollowRedirect(http_client.GET, status),
        "GET status " + status.string())
      let expected_write = (status == 307) or (status == 308)
      for method in write_methods.values() do
        h.assert_eq[Bool](
          expected_write,
          _ShouldFollowRedirect(method, status),
          method.string() + " status " + status.string())
      end
      status = status + 1
    end

class \nodoc\ iso _TestResolveRedirectSameOriginAndRelative is UnitTest
  fun name(): String => "request/redirect-origin/resolve-same-origin"

  fun ref apply(h: TestHelper) ? =>
    let origin = _ConnectionOrigin(_TestAuthority("https://api.github.com/x")?)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "https://api.github.com/y", 5),
      "https://api.github.com/y",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "https://api.github.com:443/y", 5),
      "https://api.github.com:443/y",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "HTTPS://API.GitHub.com/y", 5),
      "HTTPS://API.GitHub.com/y",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/dir/x", "/y", 5),
      "https://api.github.com:443/y",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/dir/x", "sub/y", 5),
      "https://api.github.com:443/dir/sub/y",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/a/b/c", "../y", 5),
      "https://api.github.com:443/a/y",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/dir/x?a=1", "y", 5),
      "https://api.github.com:443/dir/y",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/issues?page=1", "?page=2", 5),
      "https://api.github.com:443/issues?page=2",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "/y#frag", 5),
      "https://api.github.com:443/y#frag",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "", 5),
      "https://api.github.com:443/x",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "https://api.github.com", 5),
      "https://api.github.com",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "//api.github.com", 5),
      "https://api.github.com",
      4)
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "//api.github.com/y", 5),
      "https://api.github.com/y",
      4)
    let v6_origin = _ConnectionOrigin(_TestAuthority("https://[::1]:8443/a")?)
    _AssertFollow(
      h,
      _ResolveRedirect(v6_origin, "/dir/a", "b", 3),
      "https://[::1]:8443/dir/b",
      2)

class \nodoc\ iso _TestResolveRedirectFollowedURLParses is UnitTest
  """
  `_ParseRequestURL` must accept every URL that `_ResolveRedirect` follows and
  must return the same origin, because the request actor parses the followed
  URL to open the next hop. `ResolveURI` keeps the scheme case of the
  `Location`, so the test covers every casing of `https`.
  """
  fun name(): String => "request/redirect-origin/followed-url-parses"

  fun ref apply(h: TestHelper) ? =>
    let origin = _ConnectionOrigin(_TestAuthority("https://api.github.com/x")?)
    let locations = Array[String]
    for scheme in _Casings("https").values() do
      locations.push(scheme + "://api.github.com/y")
      locations.push(scheme + "://API.GitHub.com:443/y")
    end
    for relative in ["y"; "/y"; "../y"; "?q=1"; "//api.github.com/y"].values()
    do
      locations.push(relative)
    end
    for location in locations.values() do
      match \exhaustive\ _ResolveRedirect(origin, "/a/b", location, 5)
      | let next: _FollowRedirect =>
        match \exhaustive\ _ParseRequestURL(next.url)
        | let t: _RequestTarget =>
          h.assert_eq[http_client.Origin](origin, t.origin)
        | let e: _InvalidRequestURL =>
          h.fail("Followed " + location + " but " + e.message)
        end
      | let err: _RedirectRefused =>
        h.fail("Expected to follow " + location + ", got: " + err.message)
      end
    end

class \nodoc\ iso _TestResolveRedirectCrossOriginAndInvalid is UnitTest
  fun name(): String => "request/redirect-origin/resolve-cross-origin-invalid"

  fun ref apply(h: TestHelper) ? =>
    let origin = _ConnectionOrigin(_TestAuthority("https://api.github.com/x")?)
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https://evil.example/y", 5),
      "Refused redirect to a different origin: https://evil.example:443")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https://api.github.com:8443/y", 5),
      "Refused redirect to a different origin: https://api.github.com:8443")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "http://api.github.com:443/y", 5),
      "Refused redirect to a different origin: http://api.github.com:443")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "HTTP://api.github.com:443/y", 5),
      "Refused redirect to a different origin: http://api.github.com:443")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "//evil.example/y", 5),
      "Refused redirect to a different origin: https://evil.example:443")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "//api.github.com:8443/y", 5),
      "Refused redirect to a different origin: https://api.github.com:8443")
    let cross_userinfo = "https://api.github.com@evil.example/y"
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", cross_userinfo, 5),
      "Refused redirect to a different origin: https://evil.example:443")
    // Same-host userinfo is invalid per RFC 9110 section 4.2.4.
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https://user@api.github.com/y", 5),
      "Invalid redirect Location: https://user@api.github.com/y")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https://@api.github.com/y", 5),
      "Invalid redirect Location: https://@api.github.com/y")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "ftp://evil.example/x", 5),
      "Invalid redirect Location: ftp://evil.example/x")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "data:text/plain,hi", 5),
      "Invalid redirect Location: data:text/plain,hi")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https:path", 5),
      "Invalid redirect Location: https:path")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https:///y", 5),
      "Invalid redirect Location: https:///y")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "///y", 5),
      "Invalid redirect Location: ///y")
    let bad_chars: Array[String] val =
      [ "/repos/a/b HTTP/1.1"
        "/repos\t/a"
        "\x0bhttps://evil.example/x"
        "/a\r\nX-Injected: 1"
        "/a\x7fb" ]
    for bad in bad_chars.values() do
      _AssertRefused(
        h,
        _ResolveRedirect(origin, "/x", bad, 5),
        "Invalid redirect Location: " + bad)
    end
    let unparseable = "https://evil.example:99999/y"
    h.assert_true(uri.ParseURI(unparseable) is uri.InvalidPort)
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", unparseable, 5),
      "Invalid redirect Location: " + unparseable)
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "bad", "/y", 5),
      "Invalid redirect Location: /y")

class \nodoc\ iso _TestResolveRedirectHopBudget is UnitTest
  fun name(): String => "request/redirect-origin/hop-budget"

  fun ref apply(h: TestHelper) ? =>
    let origin = _ConnectionOrigin(_TestAuthority("https://api.github.com/x")?)
    h.assert_eq[USize](5, _MaxRedirects())
    _AssertFollow(
      h,
      _ResolveRedirect(origin, "/x", "/y", 1),
      "https://api.github.com:443/y",
      0)
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "/y", 0),
      "Too many redirects")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https://evil.example/y", 0),
      "Refused redirect to a different origin: https://evil.example:443")
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", "https://user@api.github.com/y", 0),
      "Invalid redirect Location: https://user@api.github.com/y")
    let unparseable = "https://evil.example:99999/y"
    _AssertRefused(
      h,
      _ResolveRedirect(origin, "/x", unparseable, 0),
      "Invalid redirect Location: " + unparseable)

class \nodoc\ iso _TestResolveRedirectRelativeProperty is UnitTest
  fun name(): String => "request/redirect-origin/relative-property"

  fun ref apply(h: TestHelper) ? =>
    let origin = http_client.Origin(true, "api.github.com", "443")
    h.for_all3[USize, String, String](
      recover val Generators.usize(1, 20) end,
      recover val Generators.ascii_letters(1, 12) end,
      recover val Generators.ascii_letters(1, 12) end)(
      {(hops, dir_ref, seg_ref, h)(origin) =>
        let dir: String val = dir_ref.clone()
        let seg: String val = seg_ref.clone()
        let base_path: String val = "/" + dir + "/start"
        let cases: Array[(String, String)] val =
          [(seg, "/" + dir + "/" + seg); ("/" + seg, "/" + seg)]
        for (location, expected_path) in cases.values() do
          match \exhaustive\ _ResolveRedirect(origin, base_path, location, hops)
          | let next: _FollowRedirect =>
            h.assert_eq[USize](hops - 1, next.remaining)
            match \exhaustive\ _ParseRequestURL(next.url)
            | let target: _RequestTarget =>
              h.assert_eq[http_client.Origin](origin, target.origin)
              h.assert_eq[String](expected_path, target.request_path)
            | let err: _InvalidRequestURL =>
              h.fail("Resolved URL failed _ParseRequestURL: " + err.message)
            end
          | let err: _RedirectRefused =>
            h.fail("Expected follow for " + location + ", got: " + err.message)
          end
        end
      })?

class \nodoc\ iso _TestResolveRedirectCrossOriginPortProperty is UnitTest
  fun name(): String => "request/redirect-origin/cross-origin-port-property"

  fun ref apply(h: TestHelper) ? =>
    let origin = http_client.Origin(true, "api.github.com", "443")
    let port_gen =
      recover val
        Generators.frequency[U16]([
          (2, Generators.one_of[U16]([0; 80; 442; 444; 65535]))
          (2, Generators.u16(1, 442))
          (4, Generators.u16(444, 65535))
        ])
      end
    h.for_all2[USize, U16](
      recover val Generators.usize(0, 20) end,
      port_gen)(
      {(hops, port, h)(origin) =>
        let port_str = port.string()
        let location: String val =
          "https://api.github.com:" + port_str + "/next"
        let expected: String val =
          "Refused redirect to a different origin: https://api.github.com:" +
            port_str
        match \exhaustive\ _ResolveRedirect(origin, "/start", location, hops)
        | let next: _FollowRedirect =>
          h.fail("Expected refusal for " + location + ", got: " + next.url)
        | let err: _RedirectRefused =>
          h.assert_eq[String](expected, err.message)
        end
      })?
