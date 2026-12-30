use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryLanguagesTests
  fun tests(test: PonyTest) =>
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[Array[(String, I64)] val](
        "repository-languages/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[RepositoryLanguagesOrError]
        =>
          GetRepositoryLanguages._apply_at("https://x", owner, repo, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[Array[(String, I64)] val](
      "repository-languages/template",
      {(creds: req.Credentials): Promise[RepositoryLanguagesOrError] =>
        GetRepositoryLanguages._apply_at("https://bad{", "o", "r", creds)
      } val))
    test(_TestRepositoryLanguages(
      "53002",
      "counts",
      "{\"C++\":4294967297,\"Vim Script\":0}"))
    test(_TestRepositoryLanguages("53003", "empty", "{}"))
    test(_TestRepositoryLanguages("53004", "mixed", "{\"Pony\":1,\"C\":null}"))
    test(_TestRepositoryLanguages("53005", "array", "[]"))
    test(_TestRepositoryLanguages("53006", "fraction", "{\"C\":1.5}"))
    test(_TestRepositoryLanguages("53007", "negative", "{\"C\":-1}"))
    test(_TestRepositoryLanguages("53008", "404", "oops"))
    test(_TestRepositoryLanguages("53009", "string", "{\"C\":\"2\"}"))

class \nodoc\ iso _TestRepositoryLanguages is UnitTest
  let _port: String
  let _case: String
  let _body: String

  new iso create(port: String, case': String, body: String) =>
    _port = port
    _case = case'
    _body = body

  fun name(): String => "repository-languages/" + _case

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let scenario = _case
    let status = if scenario == "404" then "404 Not Found" else "200 OK" end
    let body = _body
    let responder: _Responder =
      {(request: String): String =>
        "HTTP/1.1 " + status + "\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, scenario) =>
          GetRepositoryLanguages._apply_at(url, "o", "r", creds)
            .next[None]({(result: RepositoryLanguagesOrError) =>
              match (scenario, result)
              | ("counts", let pairs: Array[(String, I64)] val) =>
                h.assert_eq[USize](2, pairs.size())
                var cpp = false
                var vim = false
                for (language, bytes) in pairs.values() do
                  match language
                  | "C++" =>
                    h.assert_eq[I64](4294967297, bytes)
                    cpp = true
                  | "Vim Script" =>
                    h.assert_eq[I64](0, bytes)
                    vim = true
                  end
                end
                h.assert_true(cpp and vim)
              | ("empty", let pairs: Array[(String, I64)] val) =>
                h.assert_eq[USize](0, pairs.size())
              | ("404", let e: req.UnexpectedStatus) =>
                _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
              | ("counts", _) | ("empty", _) | ("404", _) =>
                h.fail("Unexpected result for " + scenario)
              | (_, req.ConversionFailed) => None
              else h.fail("Expected a conversion error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
