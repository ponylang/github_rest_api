use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _PullWriteTests
  fun tests(test: PonyTest) =>
    test(_TestPullWriteWorkflow)
    test(_TestInvalidWriteTemplate[PullRequest](
      "pull-write/invalid-template/create",
      {(creds: req.Credentials): Promise[PullRequestOrError] =>
        CreatePullRequest._apply_at(
          "https://invalid{", "o", "r", "title", "fix", "main", creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequest](
      "pull-write/invalid-template/update",
      {(creds: req.Credentials): Promise[PullRequestOrError] =>
        UpdatePullRequest._apply_at("https://invalid{", "o", "r", 42, creds)
      } val))
    test(_TestInvalidWriteTemplate[PullRequest](
      "pull-write/invalid-template/repository",
      {(creds: req.Credentials): Promise[PullRequestOrError] =>
        try
          let repo = _PullListRepository("https://invalid{", creds)?
          repo.create_pull_request("new", "fix", "main")
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ _TestPullWriteWorkflow is UnitTest
  fun name(): String => "pull-write/create-and-close"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48338"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_pull")?, sslctx)
    let repo = _PullListRepository(base_url, creds)?
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_pull\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("POST /custom HTTP/1.1\r\n") and
          _TestWriteBodyMatches(
            request,
            """
            {"title":"new","head":"org:fix","base":"main","body":"text",
              "draft":true,"maintainer_can_modify":false,"head_repo":"org/r"}
            """)
        then
          _PullWriteResponse(base_url, "201 Created", "open")
        elseif request.at("PATCH /returned HTTP/1.1\r\n") and
          _TestWriteBodyMatches(
            request,
            """
            {"title":"done","body":"fixed","state":"closed","base":"next",
              "maintainer_can_modify":true}
            """)
        then
          _PullWriteResponse(base_url, "200 OK", "closed")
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
          repo.create_pull_request(
            "new", "org:fix", "main", "text", true, false, "org/r")
            .next[None](_CloseCreatedPullRequest~apply(h))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _PullWriteResponse
  fun apply(base_url: String, status: String, state: String): String =>
    let data = _TestPullRequestJSON("x")
      .update("url", base_url + "/returned")
      .update("state", state)
      .update("title", "server " + state)
      .print()
    "HTTP/1.1 " + status + "\r\nContent-Length: " + data.size().string() +
      "\r\n\r\n" + consume data

primitive \nodoc\ _CloseCreatedPullRequest
  fun apply(h: TestHelper, result: PullRequestOrError) =>
    match \exhaustive\ result
    | let pr: PullRequest =>
      h.assert_eq[String]("server open", pr.title)
      pr.update(
        "done",
        "fixed",
        StateClosed,
        "next",
        true).next[None]({(updated: PullRequestOrError) =>
          match \exhaustive\ updated
          | let closed: PullRequest =>
            h.assert_eq[String]("server closed", closed.title)
            h.assert_eq[String]("server open", pr.title)
            h.complete(true)
          | let e: req.RequestError =>
            h.fail(e.message())
            h.complete(false)
          end
        })
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end
