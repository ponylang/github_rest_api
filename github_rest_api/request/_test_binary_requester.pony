use "files"
use http_client = "http_client"
use "net"
use "pony_test"
use "promises"

class \nodoc\ _TestDownloadRedirect is UnitTest
  fun name(): String => "request/download-redirect"

  fun ref apply(h: TestHelper) =>
    let origin = http_client.Origin(true, "api.github.com", "443")
    let url = "https://release-assets.githubusercontent.com/x?a=1%2B2"
    match _DownloadRedirect(origin, "/a", url, 2)
    | let next: _FollowRedirect =>
      h.assert_eq[String](url, next.url)
      h.assert_eq[USize](1, next.remaining)
    else h.fail("expected the release asset host")
    end
    let refused: Array[String] val =
      [ "http://release-assets.githubusercontent.com/x"
        "https://release-assets.githubusercontent.com:8443/x"
        "https://release-assets.githubusercontent.com.example.com/x"
        "https://user@release-assets.githubusercontent.com/x"
        "https://example.com/x"
        "https://api.github.com/bad path" ]
    for target in refused.values() do
      match _DownloadRedirect(origin, "/a", target + "?secret", 2)
      | let e: _RedirectDenied =>
        h.assert_false(e.message.contains("secret"))
      else h.fail("expected redirect refusal")
      end
    end
    match _DownloadRedirect(origin, "/a", url, 0)
    | let e: _RedirectDenied =>
      h.assert_eq[String]("Too many redirects", e.message)
    else h.fail("expected hop limit")
    end

class \nodoc\ iso _TestDownloadDeadline is UnitTest
  fun name(): String => "request/request-deadline/download-across-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestServerSSLContext(h)?
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let dir = FilePath.mkdtemp(FileAuth(h.env.root), "deadline.")?
    let path = dir.join("output")?
    h.expect_action("hop request received")
    h.expect_action("response started")
    h.expect_action("timed out")
    h.long_test(10_000_000_000)
    let listener =
      _TrickleTLSListener(
        h,
        sslctx,
        {(url: String)(h, creds, path, dir) =>
          let p = Promise[DownloadResult]
          BinaryRequester._redirect(
            creds, url, recover iso File(path) end, p, 1, _TestDeadlineSoon())
          p.next[None]({(r: DownloadResult) =>
            h.assert_true(r is RequestTimedOut)
            h.assert_true(path.remove())
            h.assert_true(dir.remove())
            h.complete_action("timed out")
          })
        } val where redirect_first = true)
    h.dispose_when_done(listener)

class \nodoc\ _TestDownloadCompletion is UnitTest
  fun name(): String => "request/download-completion"

  fun ref apply(h: TestHelper) =>
    match _DownloadCompletion(42, true, 50, 49)
    | let size: USize => h.assert_eq[USize](42, size)
    else h.fail("expected a completed download")
    end
    h.assert_true(_DownloadCompletion(42, false, 50, 49) is DownloadWriteFailed)
    h.assert_true(_DownloadCompletion(42, true, 50, 50) is RequestTimedOut)
    h.assert_true(_DownloadCompletion(42, false, 50, 51) is RequestTimedOut)

class \nodoc\ _TestDownloadLimit is UnitTest
  fun name(): String => "request/download-limit"

  fun ref apply(h: TestHelper) =>
    _check(h, 200, 2_147_483_648)
    _check(h, 404, 10_485_760)

  fun _check(h: TestHelper, status: U16, limit: USize) =>
    h.assert_true(_DownloadLimit.fits(status, limit - 1, 1))
    h.assert_false(_DownloadLimit.fits(status, limit - 1, 2))
    h.assert_false(_DownloadLimit.fits(status, limit, USize.max_value()))
    h.assert_false(_DownloadLimit.fits(status, limit + 1, 0))

class \nodoc\ iso _TestDownloadExpired is UnitTest
  fun name(): String => "request/request-deadline/download-already-passed"

  fun ref apply(h: TestHelper) ? =>
    let creds = Credentials(TCPConnectAuth(h.env.root))
    let dir = FilePath.mkdtemp(FileAuth(h.env.root), "expired.")?
    let path = dir.join("output")?
    let p = Promise[DownloadResult]
    h.long_test(5_000_000_000)
    // The deadline check must precede even URL parsing.
    BinaryRequester._redirect(
      creds, "invalid", recover iso File(path) end, p, 1, 0)
    p.next[None]({(r: DownloadResult) =>
      h.assert_true(r is RequestTimedOut)
      h.assert_true(path.remove())
      h.assert_true(dir.remove())
      h.complete(true)
    })
