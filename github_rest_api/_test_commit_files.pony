use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _TestCommitFilesTests
  fun tests(test: PonyTest) =>
    test(_TestCommitFilesLinks)
    test(_TestCommitFilesRejectOtherCommit)
    test(_TestCommitResultReceiverConverterError)
    test(_TestFollowsNextPage[CommitFile](
      "commit-files/follows-next-page",
      "48264",
      _TestCommitJSON("first").print(),
      _TestCommitJSON("first")
        .update("files", JSONArray.push(_TestCommitFileJSON("second")))
        .print(),
      "filename_first",
      "filename_second",
      {(f: CommitFile): String => f.filename } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitFile] | req.RequestError)]
      =>
        GetCommit._apply_at(base_url, "o", "r", "abc", creds)
          .next[(PaginatedList[CommitFile] | req.RequestError)](
            {(result: CommitOrError)
              : (PaginatedList[CommitFile] | req.RequestError)
            =>
              match \exhaustive\ result
              | let c: Commit => c.files
              | let e: req.RequestError => e
              end
            })
      } val))

class \nodoc\ _TestCommitFilesLinks is UnitTest
  """
  `CommitJSONConverter` gives `files` the `prev` and `next` targets of the
  `Link` header, and following them sends a request to each target.
  """
  fun name(): String => "commit-files/links"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48263"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let commit = _TestCommitJSON("x")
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
        {()(h, creds, commit, link) =>
          let files =
            try
              CommitJSONConverter(JSONNav(commit), link, creds)?.files
            else
              h.fail("Converter raised an error")
              h.complete(false)
              return
            end
          match \exhaustive\ files.next_page()
          | let next: Promise[(PaginatedList[CommitFile] | req.RequestError)] =>
            next.next[None](
              {(result: (PaginatedList[CommitFile] | req.RequestError))
                (h, files)
              =>
                if _TestCheck418Body[PaginatedList[CommitFile]](
                  h, result, "GET /next?page=3 HTTP/1.1")
                then
                  match \exhaustive\ files.prev_page()
                  | let prev:
                    Promise[(PaginatedList[CommitFile] | req.RequestError)]
                  =>
                    prev.next[None](
                      {(prev_result:
                        (PaginatedList[CommitFile] | req.RequestError))
                      =>
                        if _TestCheck418Body[PaginatedList[CommitFile]](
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

class \nodoc\ _TestCommitFilesRejectOtherCommit is UnitTest
  """
  A next page that holds a different commit fails with `ConversionFailed`
  instead of returning that commit's files. This happens when the request
  names a branch that moves between pages, because a `Link` target repeats
  the ref of the request.
  """
  fun name(): String => "commit-files/reject-other-commit"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let host = _TestHost()
    let port: String = "48265"
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let base_url = _TestURL(host, port, "")
    let page2_url = _TestURL(host, port, "/page2")
    let page1_body: String val = _TestCommitJSON("first").print()
    let page2_body: String val = _TestCommitJSON("second").print()
    let responder: _Responder =
      {(request: String)(page1_body, page2_body, page2_url): String =>
        if request.at("GET /page2 ") then
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + page2_body.size().string() + "\r\n" +
            "\r\n" +
            page2_body
        else
          "HTTP/1.1 200 OK\r\n" +
            "Link: <" + page2_url + ">; rel=\"next\"\r\n" +
            "Content-Length: " + page1_body.size().string() + "\r\n" +
            "\r\n" +
            page1_body
        end
      } val

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, creds, base_url) =>
          GetCommit._apply_at(base_url, "o", "r", "main", creds).next[None](
            {(result: CommitOrError)(h) =>
              match \exhaustive\ result
              | let c: Commit =>
                match \exhaustive\ c.files.next_page()
                | let next:
                  Promise[(PaginatedList[CommitFile] | req.RequestError)]
                =>
                  next.next[None](
                    {(page2: (PaginatedList[CommitFile] | req.RequestError)) =>
                      match \exhaustive\ page2
                      | let _: PaginatedList[CommitFile] =>
                        h.fail("a page of another commit should not convert")
                        h.complete(false)
                      | let e: req.RequestError =>
                        h.assert_true(e is req.ConversionFailed)
                        h.complete(e is req.ConversionFailed)
                      end
                    })
                | None =>
                  h.fail("page 1 should have a next page")
                  h.complete(false)
                end
              | let e: req.RequestError =>
                h.fail("page 1 error: " + e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCommitResultReceiverConverterError is UnitTest
  """
  A commit response that does not convert fulfills the Promise with
  `ConversionFailed`.
  """
  fun name(): String => "result-receivers/commit/converter-error"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[CommitOrError]
    p.next[None](
      {(result: CommitOrError)(h) =>
        match \exhaustive\ result
        | let _: Commit =>
          h.fail("Expected RequestError, got Commit")
          h.complete(false)
        | let e: req.RequestError =>
          h.assert_true(e is req.ConversionFailed)
          // The fixed text keeps the response body out of the message.
          h.assert_eq[String]("Unable to convert json response", e.message())
          h.complete(true)
        end
      })
    _CommitResultReceiver(p).success(
      JSONNav(JSONObject.update("body", "private-body")),
      "",
      _TestDummyCredentials(h))
