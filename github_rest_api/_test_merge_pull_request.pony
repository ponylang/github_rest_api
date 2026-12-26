use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _MergePullRequestTests
  fun tests(test: PonyTest) =>
    test(_TestMergeResultFields)
    test(_TestInvalidWriteTemplate[PullRequestMergeResult](
      "merge-write/invalid-template",
      {(creds: req.Credentials): Promise[PullRequestMergeResultOrError] =>
        MergePullRequest._apply_at("https://bad{", "o", "r", 42, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestMergeResult](
      "merge-write/invalid-owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestMergeResultOrError] =>
        MergePullRequest._apply_at(
          "https://example.invalid", ".", "r", 42, creds)
      } val))
    test(_TestInvalidPathSegmentError[PullRequestMergeResult](
      "merge-write/invalid-repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PullRequestMergeResultOrError] =>
        MergePullRequest._apply_at(
          "https://example.invalid", "o", "..", 42, creds)
      } val))
    test(_TestMergeResponse("48700", 200))
    test(_TestMergeResponse("48701", 307))
    test(_TestMergeResponse("48702", 302))
    test(_TestMergeResponse("48703", 405))
    test(_TestMergeResponse("48704", 409))
    test(_TestMergeResponse("48705", 204))

class \nodoc\ _TestMergeResultFields is UnitTest
  fun name(): String => "merge-write/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = JSONObject
      .update("sha", "result")
      .update("merged", false)
      .update("message", "not merged")
    let r =
      PullRequestMergeResultJSONConverter(
        JSONNav(obj), _TestDummyCredentials(h))?
    h.assert_eq[String]("result", r.sha)
    h.assert_false(r.merged)
    h.assert_eq[String]("not merged", r.message)
    _TestRequiredFields(
      h, PullRequestMergeResultJSONConverter, obj, ["sha"; "merged"; "message"])
    _TestRejectsMalformed(
      h,
      PullRequestMergeResultJSONConverter,
      obj,
      [("sha", None); ("merged", "true"); ("message", I64(1))])

class \nodoc\ iso _TestMergeResponse is UnitTest
  let _port: String
  let _status: U16

  new iso create(port: String, status: U16) =>
    _port = port
    _status = status

  fun name(): String => "merge-write/status-" + _status.string()

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_merge")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let responder: _Responder =
      {(request: String)(status): String =>
        if not (request.contains("\r\nauthorization: Bearer ghp_merge\r\n") and
          _TestWriteBodyMatches(
            request, """{"sha":"abc","merge_method":"squash"}"""))
        then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if request.at("PUT /repos/o/r/pulls/42/merge HTTP/1.1\r\n") then
          if (status == 307) or (status == 302) then
            return "HTTP/1.1 " + status.string() + " Redirect\r\n" +
              "Location: /new\r\nContent-Length: 0\r\n\r\n"
          elseif status == 204 then
            return "HTTP/1.1 204 No Content\r\n\r\n"
          elseif status != 200 then
            return "HTTP/1.1 " + status.string() + " Error\r\n" +
              "Content-Length: 6\r\n\r\nfailed"
          end
        elseif not request.at("PUT /new HTTP/1.1\r\n") then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        end
        let body =
          """
          {"sha":"6dcb09b5b57875f334f61aebed695e2e4193db5e","merged":true,
          "message":"Pull Request successfully merged"}
          """
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, url, creds) =>
          let result =
            if status == 307 then
              try
                _PRMergeTestFixture.pr(url, 42, creds)?
                  .merge("abc", SquashMerge)
              else
                Promise[PullRequestMergeResultOrError]
                  .> apply(req.ConversionFailed)
              end
            else
              MergePullRequest._apply_at(
                url, "o", "r", 42, creds, "abc", SquashMerge)
            end
          result.next[None]({(r: PullRequestMergeResultOrError) =>
            match \exhaustive\ r
            | let merged: PullRequestMergeResult =>
              h.assert_true((status == 200) or (status == 307))
              h.assert_true(merged.merged)
              h.assert_eq[String](
                "6dcb09b5b57875f334f61aebed695e2e4193db5e", merged.sha)
              h.assert_eq[String](
                "Pull Request successfully merged", merged.message)
            | let e: req.UnexpectedStatus =>
              h.assert_false((status == 200) or (status == 307))
              h.assert_eq[U16](status, e.status())
              let body =
                if (status == 405) or (status == 409) then "failed" else "" end
              h.assert_eq[String](body, e.response_body())
            | let e: req.RequestError => h.fail(e.message())
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
