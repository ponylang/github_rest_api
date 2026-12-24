use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ReleaseTestRepository
  fun apply(base_url: String, creds: req.Credentials): Repository ? =>
    let json = _TestRepositoryJSON("x")
      .update("releases_url", base_url + "/mock/releases{/id}")
    RepositoryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _ReleaseLookupTests
  fun tests(test: PonyTest) =>
    test(_TestLatestRelease)
    test(_TestReleaseInvalidTemplate)
    test(_TestReleaseListInvalidTemplate)
    test(_TestFollowsNextPage[Release](
      "releases/follows-next-page",
      "48285",
      JSONArray.push(_TestReleaseJSON("first")).print(),
      JSONArray.push(_TestReleaseJSON("second")).print(),
      "rtag_first",
      "rtag_second",
      {(release: Release): String => release.tag_name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Release] | req.RequestError)]
      =>
        GetRepositoryReleases._apply_at(base_url, "o", "r", creds)
      } val))

class \nodoc\ _TestLatestRelease is UnitTest
  fun name(): String => "releases/latest"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48286"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let responder: _Responder =
      {(request: String): String =>
        let body = _TestReleaseJSON("latest").update("draft", false).print()
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + consume body
      } val

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          GetLatestRelease._apply_at(base_url, "o", "r", creds).next[None](
            {(result: ReleaseOrError) =>
              match \exhaustive\ result
              | let release: Release =>
                h.assert_eq[String]("rtag_latest", release.tag_name)
                h.assert_eq[USize](1, release.assets.size())
                h.complete(true)
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestReleaseInvalidTemplate is UnitTest
  fun name(): String => "releases/invalid-template"

  fun ref apply(h: TestHelper) ? =>
    let repo =
      _ReleaseTestRepository("https://invalid{", _TestDummyCredentials(h))?
    h.long_test(2_000_000_000)
    repo.get_latest_release().next[None]({(result: ReleaseOrError) =>
      match result
      | let _: req.InvalidURL => None
      else h.fail("expected InvalidURL")
      end
      h.complete(true)
    })

class \nodoc\ _TestReleaseListInvalidTemplate is UnitTest
  fun name(): String => "releases/list-invalid-template"

  fun ref apply(h: TestHelper) ? =>
    let repo =
      _ReleaseTestRepository("https://invalid{", _TestDummyCredentials(h))?
    h.long_test(2_000_000_000)
    repo.get_releases().next[None](
      {(result: (PaginatedList[Release] | req.RequestError)) =>
        match result
        | let _: req.InvalidURL => None
        else h.fail("expected InvalidURL")
        end
        h.complete(true)
      })
