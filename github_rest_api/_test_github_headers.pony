use "net"
use "pony_test"
use req = "request"

primitive \nodoc\ _TestMissingGitHubHeaders
  """
  Returns the required GitHub header lines that `request` lacks, one per
  line, or an empty string when it has all of them. `extra` lists more lines
  that this request must also carry. Each line must appear in full, between
  line breaks.
  """
  fun apply(
    request: String,
    token: String,
    extra: Array[String] val = recover val Array[String] end)
    : String
  =>
    let required =
      recover val
        [ "user-agent: Pony GitHub Rest API Client"
          "accept: application/vnd.github.v3+json"
          "x-github-api-version: 2026-03-10"
          "authorization: Bearer " + token ]
          .> append(extra)
      end
    recover val
      let missing = String
      for line in required.values() do
        if not request.contains("\r\n" + line + "\r\n") then
          missing.append(line)
          missing.append("\n")
        end
      end
      missing
    end

class \nodoc\ _TestJSONRequesterSendsGitHubHeaders is UnitTest
  fun name(): String =>
    "request-actors/json-requester/github-headers-sent"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48121"
    let url = _TestURL(_TestHost(), port, "/headers")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_hdr_test")?, ssl_ctx' = sslctx)
    let receiver = _TestJSONSuccessReceiver(h, "result", "ok")
    let responder: _Responder =
      {(request: String): String =>
        let missing = _TestMissingGitHubHeaders(request, "ghp_hdr_test")
        if missing.size() == 0 then
          let body = """{"result":"ok"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 400 Bad Request\r\n" +
            "Content-Length: " + missing.size().string() + "\r\n" +
            "\r\n" +
            missing
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.JSONRequester.get(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestNoContentRequesterSendsGitHubHeaders is UnitTest
  fun name(): String =>
    "request-actors/no-content-requester/github-headers-sent"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48122"
    let url = _TestURL(_TestHost(), port, "/headers")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_hdr_test")?, ssl_ctx' = sslctx)
    let receiver = _TestDeleteSuccessReceiver(h)
    let responder: _Responder =
      {(request: String): String =>
        let missing =
          _TestMissingGitHubHeaders(
            request, "ghp_hdr_test", ["content-length: 0"])
        if missing.size() == 0 then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\n" +
            "Content-Length: " + missing.size().string() + "\r\n" +
            "\r\n" +
            missing
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.NoContentRequester.put(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestCheckRequesterSendsGitHubHeaders is UnitTest
  fun name(): String =>
    "request-actors/check-requester/github-headers-sent"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48123"
    let url = _TestURL(_TestHost(), port, "/headers")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_hdr_test")?, ssl_ctx' = sslctx)
    let receiver = _TestCheckSuccessReceiver(h, true)
    let responder: _Responder =
      {(request: String): String =>
        let missing = _TestMissingGitHubHeaders(request, "ghp_hdr_test")
        if missing.size() == 0 then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\n" +
            "Content-Length: " + missing.size().string() + "\r\n" +
            "\r\n" +
            missing
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.CheckRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestLinkedJSONRequesterSendsGitHubHeaders is UnitTest
  fun name(): String =>
    "request-actors/linked-requester/github-headers-sent"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port: String = "48124"
    let url = _TestURL(_TestHost(), port, "/headers")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root)
        where token' = _TestToken("ghp_hdr_test")?, ssl_ctx' = sslctx)
    let receiver = _TestLinkedSuccessReceiver(h, "result", "ok", "")
    let responder: _Responder =
      {(request: String): String =>
        let missing = _TestMissingGitHubHeaders(request, "ghp_hdr_test")
        if missing.size() == 0 then
          let body = """{"result":"ok"}"""
          "HTTP/1.1 200 OK\r\n" +
            "Content-Length: " + body.size().string() + "\r\n" +
            "\r\n" +
            body
        else
          "HTTP/1.1 400 Bad Request\r\n" +
            "Content-Length: " + missing.size().string() + "\r\n" +
            "\r\n" +
            missing
        end
      } val
    h.long_test(5_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(creds, url, receiver) =>
          req.LinkedJSONRequester(creds, url, receiver)
        } val)
    h.dispose_when_done(listener)
