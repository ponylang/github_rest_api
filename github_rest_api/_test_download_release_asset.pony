use "files"
use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _DownloadTests
  fun tests(test: PonyTest) =>
    test(_TestAssetDownload("empty", "49002", _reply(200, ""), ""))
    test(_TestAssetDownload(
      "chunked",
      "49003",
      "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n" +
        "2\r\na\x00\r\n2\r\n" + String.from_array([U8(255); 122]) +
        "\r\n0\r\n\r\n",
      String.from_array([U8(97); 0; 255; 122])))
    test(_TestAssetDownload(
      "missing", "49004", _reply(404, "gone"), ""
      where check = {(h: TestHelper, r: req.DownloadResult) =>
        match r
        | let e: req.UnexpectedStatus =>
          h.assert_eq[U16](404, e.status())
          h.assert_eq[String]("gone", e.response_body())
        else h.fail("expected HTTP 404")
        end
        None
      } val))
    test(_TestAssetDownload(
      "rate",
      "49005",
      _reply(403, """{"message":"rate limit exceeded"}"""),
      ""
      where check = {(h: TestHelper, r: req.DownloadResult) =>
        match r
        | let e: req.RateLimited => h.assert_eq[U16](403, e.status())
        else h.fail("expected a rate limit")
        end
        None
      } val))
    test(_TestAssetDownload(
      "early-close",
      "49006",
      "HTTP/1.1 200 OK\r\nContent-Length: 6\r\n\r\nabc",
      "abc" where close = true,
      check = {(h: TestHelper, r: req.DownloadResult) =>
        h.assert_true(r is req.ConnectionClosedEarly)
        None
      } val))
    test(_TestAssetDownload(
      "malformed", "49007", "not HTTP\r\n\r\n", "" where close = true,
      check = {(h: TestHelper, r: req.DownloadResult) =>
        h.assert_true(r is req.InvalidHTTPResponse)
        None
      } val))
    let redirects: Array[U16] val = [301; 302; 307; 308]
    for status in redirects.values() do
      test(_TestAssetDownload(
        "redirect-" + status.string(),
        (status + 48_720).string(),
        _reply(200, "bytes"),
        "bytes"
        where redirect = status))
    end
    test(_TestAssetDownload(
      "refused",
      "49009",
      "HTTP/1.1 302 Found\r\nLocation: https://example.invalid/?secret\r\n" +
        "Content-Length: 0\r\n\r\n",
      ""
      where check = {(h: TestHelper, r: req.DownloadResult) =>
        match r
        | let e: req.RedirectRefused =>
          h.assert_eq[U16](302, e.status())
          h.assert_false(e.message().contains("secret"))
        else h.fail("expected redirect refusal")
        end
      } val))
    test(_TestAssetDownload(
      "redirect-error",
      "49010",
      _reply(404, "secret"),
      "" where redirect = 302,
      check = {(h: TestHelper, r: req.DownloadResult) =>
        match r
        | let e: req.UnexpectedStatus =>
          h.assert_eq[U16](404, e.status())
          h.assert_eq[String]("", e.response_body())
        else h.fail("expected HTTP 404")
        end
        None
      } val))
    test(_TestAssetDownload(
      "redirect-rate",
      "49011",
      "HTTP/1.1 429 Limit\r\nRetry-After: 10\r\n" +
        "Content-Length: 6\r\n\r\nsecret",
      "" where redirect = 302,
      check = {(h: TestHelper, r: req.DownloadResult) =>
        match r
        | let e: req.RateLimited =>
          h.assert_eq[U16](429, e.status())
          h.assert_eq[String]("", e.response_body())
          h.assert_true(e.retry_at() isnt None)
        else h.fail("expected a rate limit")
        end
      } val))
    test(_TestAssetDownload("large", "49012", "", "" where large = 200))
    test(_TestAssetDownload("error-limit", "49013", "", "" where large = 404))
    test(_TestAssetDownload("error-over", "49014", "", "" where large = 500))
    test(_TestAssetDownload(
      "size-limit",
      "49015",
      "HTTP/1.1 200 OK\r\nContent-Length: 2147483648\r\n\r\n",
      "" where close = true,
      check = {(h: TestHelper, r: req.DownloadResult) =>
        h.assert_true(r is req.ConnectionClosedEarly)
        None
      } val))
    test(_TestAssetDownload(
      "size-over",
      "49016",
      "HTTP/1.1 200 OK\r\nContent-Length: 2147483649\r\n\r\n",
      "" where close = true,
      check = {(h: TestHelper, r: req.DownloadResult) =>
        h.assert_true(r is req.InvalidHTTPResponse)
        None
      } val))
    test(_TestDownloadChain(5, "49017"))
    test(_TestDownloadChain(6, "49018"))
    test(_TestUntrustedDownload)
    let invalid: Array[String] val =
      [ "owner"; "repo"; "template"; "nonempty"; "offset"; "closed"; "url"
        "read-only"; "no-seek"; "no-stat" ]
    for kind in invalid.values() do
      test(_TestDownloadInvalid(kind))
    end

  fun _reply(status: U16, body: String): String =>
    "HTTP/1.1 " + status.string() + " Result\r\nContent-Length: " +
      body.size().string() + "\r\n\r\n" + body

class \nodoc\ iso _TestAssetDownload is UnitTest
  let _name: String
  let _port: String
  let _reply: String
  let _expected: String
  let _oo: Bool
  let _redirect: U16
  let _large: U16
  let _close: Bool
  let _check: ({(TestHelper, req.DownloadResult)} val | None)

  new iso create(
    name': String,
    port: String,
    reply: String,
    expected: String,
    oo: Bool = false,
    redirect: U16 = 0,
    large: U16 = 0,
    close: Bool = false,
    check: ({(TestHelper, req.DownloadResult)} val | None) = None)
  =>
    _name = name'
    _port = port
    _reply = reply
    _expected = expected
    _oo = oo
    _redirect = redirect
    _large = large
    _close = close
    _check = check

  fun name(): String =>
    if _name.at("operation-request-line/") then _name
    else "asset-download/" + _name
    end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root),
        _TestToken("ghp_asset")?,
        sslctx)
    let base = _TestURL(_TestHost(), _port, "")
    let dir = FilePath.mkdtemp(FileAuth(h.env.root), "download.")?
    let path = dir.join("output")?
    let oo = _oo
    let json = JSONNav(_TestAssetJSON("a").update("url", base + "/custom"))
    let asset = AssetJSONConverter(json, creds)?
    let route =
      if oo then "/custom"
      else "/repos/a%2Fb/x%20y/releases/assets/4700000000"
      end
    let large = _large
    let data: String val =
      if large == 0 then _expected
      elseif large == 404 then recover val "a" * 10_485_760 end
      else recover val "a" * 10_485_761 end
      end
    let reply =
      if large == 0 then _reply
      else _DownloadTests._reply(large, data)
      end
    let redirect = _redirect
    let check = _check
    let responder: _Responder =
      {(request: String)(h, reply, route, redirect): String =>
        h.assert_true(request.contains("\r\naccept: application/octet-stream\r\n"))
        if (redirect != 0) and request.at("GET /file?key=secret HTTP/1.1\r\n")
        then
          h.assert_false(request.contains("\r\nauthorization:"))
          return reply
        end
        h.assert_true(request.at("GET " + route + " HTTP/1.1\r\n"))
        h.assert_true(
          request.contains("\r\nauthorization: Bearer ghp_asset\r\n"))
        if redirect == 0 then return reply end
        "HTTP/1.1 " + redirect.string() + " Found\r\n" +
          "Location: /file?key=secret\r\nContent-Length: 0\r\n\r\n"
      } val
    h.long_test(20_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, path, dir, asset, oo, base, creds, large, check, data) =>
          let file = recover iso File(path) end
          let p =
            if oo then asset.download(consume file)
            else
              DownloadReleaseAsset._apply_at(
                base, "a/b", "x y", 4_700_000_000, consume file, creds)
            end
          p.next[None]({(r: req.DownloadResult) =>
            match check
            | let verify: {(TestHelper, req.DownloadResult)} val => verify(h, r)
            else
              match (large, r)
              | (500, req.InvalidHTTPResponse) => None
              | (404, let e: req.UnexpectedStatus) =>
                h.assert_eq[U16](404, e.status())
                h.assert_true(e.response_body() == data)
              | (let status: U16, let n: USize) if status <= 200 =>
                h.assert_eq[USize](data.size(), n)
              else h.fail("unexpected download result")
              end
            end
            let expected = if large > 200 then "" else data end
            _CheckDownloadFile(h, path, dir, expected)
          })
        } val,
        _close)
    h.dispose_when_done(listener)

primitive \nodoc\ _CheckDownloadFile
  fun apply(h: TestHelper, path: FilePath, dir: FilePath, expected: String) =>
    let f = File.open(path)
    h.assert_true(f.valid())
    h.assert_eq[USize](expected.size(), f.size())
    if expected.size() > 0 then
      h.assert_true(f.read_string(expected.size()) == expected)
    end
    f.dispose()
    h.assert_true(path.remove())
    h.assert_true(dir.remove())
    h.complete(true)

class \nodoc\ iso _TestDownloadInvalid is UnitTest
  let _kind: String

  new iso create(kind: String) => _kind = kind

  fun name(): String => "asset-download/invalid-" + _kind

  fun ref apply(h: TestHelper) ? =>
    let dir = FilePath.mkdtemp(FileAuth(h.env.root), "invalid.")?
    let path = dir.join("output")?
    let creds = _TestDummyCredentials(h)
    let kind = _kind
    let file: File iso =
      if kind == "read-only" then
        File(path).dispose()
        recover iso File.open(path) end
      elseif (kind == "no-seek") or (kind == "no-stat") then
        File(path).dispose()
        let missing = if kind == "no-seek" then FileSeek else FileStat end
        let caps = recover val FileCaps .> all() .> unset(missing) end
        let output = dir.join("output", caps)?
        recover iso File(output) end
      else
        recover iso File(path) end
      end
    h.assert_true(file.valid())
    if kind == "nonempty" then
      h.assert_true(file.write("keep"))
      file.seek_start(0)
      h.assert_eq[USize](0, file.position())
    elseif kind == "offset" then
      file.seek_start(4)
      h.assert_eq[USize](4, file.position())
      h.assert_eq[USize](0, file.size())
    end
    if kind == "closed" then file.dispose() end
    h.long_test(5_000_000_000)
    let base = if kind == "template" then "https://bad{" else "invalid" end
    let owner = if kind == "owner" then "." else "o" end
    let repo = if kind == "repo" then ".." else "r" end
    DownloadReleaseAsset._apply_at(
      base, owner, repo, 7, consume file, creds)
      .next[None]({(r: req.DownloadResult) =>
        match r
        | req.DownloadWriteFailed =>
          h.assert_true(
            (kind == "closed") or (kind == "nonempty") or
              (kind == "offset") or (kind == "read-only") or
              (kind == "no-seek") or (kind == "no-stat"))
        | let e: req.InvalidURL =>
          let expected =
            match kind
            | "owner" => "Owner cannot be empty, \".\", or \"..\""
            | "repo" => "Repository cannot be empty, \".\", or \"..\""
            | "template" => "Unable to parse URL"
            | "url" => "Unable to parse URL"
            else "expected a file error"
            end
          h.assert_eq[String](expected, e.message())
        else h.fail("expected a failure")
        end
        let expected = if kind == "nonempty" then "keep" else "" end
        _CheckDownloadFile(h, path, dir, expected)
      })

class \nodoc\ iso _TestDownloadChain is UnitTest
  let _hops: USize
  let _port: String

  new iso create(hops: USize, port: String) =>
    _hops = hops
    _port = port

  fun name(): String =>
    if _hops == 5 then "asset-download/five-redirects"
    else "asset-download/six-redirects"
    end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let dir = FilePath.mkdtemp(FileAuth(h.env.root), "chain.")?
    let path = dir.join("output")?
    let url = _TestURL(_TestHost(), _port, "/0")
    let hops = _hops
    let responder: _Responder =
      {(request: String)(h, hops): String =>
        var hop: USize = 0
        while hop <= hops do
          if request.at("GET /" + hop.string() + " ") then
            if hop == hops then return _DownloadTests._reply(200, "ok") end
            return "HTTP/1.1 302 Found\r\nLocation: /" +
              (hop + 1).string() + "\r\nContent-Length: 0\r\n\r\n"
          end
          hop = hop + 1
        end
        h.fail("unexpected redirect path")
        _DownloadTests._reply(404, "")
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(creds, url, path, h, hops, dir) =>
          let p = Promise[req.DownloadResult]
          req.BinaryRequester.get(creds, url, recover iso File(path) end, p)
          p.next[None]({(r: req.DownloadResult) =>
            match (hops, r)
            | (5, let n: USize) => h.assert_eq[USize](2, n)
            | (6, let e: req.RedirectRefused) =>
              h.assert_eq[String]("Too many redirects", e.message())
            else h.fail("unexpected result at the redirect limit")
            end
            let data = if hops == 5 then "ok" else "" end
            _CheckDownloadFile(h, path, dir, data)
          })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ iso _TestUntrustedDownload is UnitTest
  fun name(): String => "asset-download/untrusted-cert"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root), _TestToken("ghp_asset")?)
    let dir = FilePath.mkdtemp(FileAuth(h.env.root), "cert.")?
    let path = dir.join("output")?
    let port = "49019"
    let url = _TestURL(_TestHost(), port, "/asset")
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        _TestUnverifiedRequestResponder(h, _DownloadTests._reply(200, "ok")),
        {()(creds, url, path, h, dir) =>
          let p = Promise[req.DownloadResult]
          req.BinaryRequester.get(creds, url, recover iso File(path) end, p)
          p.next[None]({(r: req.DownloadResult) =>
            match r
            | let e: req.ConnectionFailed =>
              h.assert_true(e.reason() is ConnectionFailedSSL)
            else h.fail("expected TLS failure")
            end
            _CheckDownloadFile(h, path, dir, "")
          })
        } val)
    h.dispose_when_done(listener)
