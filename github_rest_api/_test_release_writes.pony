use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ReleaseWriteTests
  fun tests(test: PonyTest) =>
    test(_TestReleaseWriteWorkflow)
    test(_TestInvalidWriteTemplate[Release](
      "release-write/invalid-template/update",
      {(creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at("https://invalid{", "o", "r", 123, creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "release-write/invalid-template/delete",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteRelease._apply_at("https://invalid{", "o", "r", 123, creds)
      } val))

class \nodoc\ _TestReleaseWriteWorkflow is UnitTest
  fun name(): String => "release-write/get-update-delete"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48352"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_release")?, sslctx)
    let repo = _ReleaseTestRepository(base_url, creds)?
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_release\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /mock/releases/123 HTTP/1.1\r\n") then
          _ReleaseWriteResponse(base_url + "/returned", "v1.0.0", true, false)
        elseif request.at("PATCH /returned HTTP/1.1\r\n") and
          _TestWriteBodyMatches(
            request,
            """
            {"tag_name":"v2.0.0","name":"Release 2.0","body":"notes",
              "target_commitish":"main","draft":false,"prerelease":true}
            """)
        then
          _ReleaseWriteResponse(base_url + "/updated", "v2.0.0", false, true)
        elseif request.at("DELETE /updated HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, repo) =>
          repo.get_release(123)
            .next[None](_UpdateAndDeleteRelease~apply(h))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _ReleaseWriteResponse
  fun apply(
    url: String,
    tag_name: String,
    draft: Bool,
    prerelease: Bool)
    : String
  =>
    let data = _TestReleaseJSON("x")
      .update("url", url)
      .update("tag_name", tag_name)
      .update("draft", draft)
      .update("prerelease", prerelease)
      .print()
    "HTTP/1.1 200 OK\r\nContent-Length: " + data.size().string() +
      "\r\n\r\n" + consume data

primitive \nodoc\ _UpdateAndDeleteRelease
  fun apply(h: TestHelper, result: ReleaseOrError) =>
    match \exhaustive\ result
    | let release: Release =>
      h.assert_eq[String]("v1.0.0", release.tag_name)
      h.assert_true(release.draft)
      h.assert_false(release.prerelease)
      release.update(
        "v2.0.0",
        "Release 2.0",
        "notes",
        "main",
        false,
        true).next[None]({(updated_result: ReleaseOrError) =>
          match \exhaustive\ updated_result
          | let updated: Release =>
            h.assert_eq[String]("v2.0.0", updated.tag_name)
            h.assert_false(updated.draft)
            h.assert_true(updated.prerelease)
            h.assert_eq[String]("v1.0.0", release.tag_name)
            h.assert_true(release.draft)
            h.assert_false(release.prerelease)
            updated.delete().next[None]({(deleted: req.DeletedOrError) =>
              match \exhaustive\ deleted
              | req.Deleted => h.complete(true)
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              end
            })
          | let e: req.RequestError =>
            h.fail(e.message())
            h.complete(false)
          end
        })
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end
