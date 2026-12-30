use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _RepositoryLicenseTests
  fun tests(test: PonyTest) =>
    for (name, owner, repo) in
      [("Owner", ".", "r"); ("Repository", "o", "..")].values()
    do
      test(_TestInvalidPathSegmentError[RepositoryLicense](
        "repository-license/" + name,
        name + " cannot be empty, \".\", or \"..\"",
        {(creds: req.Credentials)(owner, repo)
          : Promise[RepositoryLicenseOrError]
        =>
          GetRepositoryLicense._apply_at("https://x", owner, repo, creds)
        } val))
    end
    test(_TestInvalidWriteTemplate[RepositoryLicense](
      "repository-license/template",
      {(creds: req.Credentials): Promise[RepositoryLicenseOrError] =>
        GetRepositoryLicense._apply_at("https://bad{", "o", "r", creds)
      } val))
    test(_TestInvalidPathSegmentError[RepositoryLicense](
      "repository-license/ref",
      "Git reference cannot be empty",
      {(creds: req.Credentials): Promise[RepositoryLicenseOrError] =>
        GetRepositoryLicense._apply_at("https://x", "o", "r", creds, "")
      } val))
    for (name, suffix) in [("query", "?q"); ("fragment", "#f")].values() do
      test(_TestInvalidPathSegmentError[RepositoryLicense](
        "repository-license/" + name,
        "Expected a repository URL without a query or fragment",
        {(creds: req.Credentials)(suffix): Promise[RepositoryLicenseOrError] =>
          try
            _WorkflowDispatchTests.repo("https://x" + suffix, creds)?
              .get_license()
          else
            Promise[RepositoryLicenseOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end
    let file = _RepositoryContentTests.file()
    let license = _TestLicenseJSON("x")
    let data = file.update("license", license)
    let other = license.update("key", "other")
      .update("name", "Other")
      .update("spdx_id", "NOASSERTION")
      .update("url", None)
    test(_TestRepositoryLicense("53110", "file", data.print()))
    test(_TestRepositoryLicense(
      "53111",
      "other",
      file.update("license", other).print()))
    test(_TestRepositoryLicense(
      "53112",
      "wrong-type",
      data.update("type", "dir").print()))
    test(_TestRepositoryLicense("53113", "missing", file.print()))
    test(_TestRepositoryLicense(
      "53114",
      "null",
      file.update("license", None).print()))
    test(_TestRepositoryLicense(
      "53115",
      "malformed",
      file.update("license", license.update("key", I64(4))).print()))
    test(_TestRepositoryLicense("53116", "404", "oops"))

class \nodoc\ iso _TestRepositoryLicense is UnitTest
  let _port: String
  let _case: String
  let _body: String

  new iso create(port: String, case': String, body: String) =>
    _port = port
    _case = case'
    _body = body

  fun name(): String => "repository-license/" + _case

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
          GetRepositoryLicense._apply_at(url, "o", "r", creds)
            .next[None]({(result: RepositoryLicenseOrError) =>
              match (scenario, result)
              | ("file", let data: RepositoryLicense) =>
                h.assert_eq[String]("a", data.file.name)
                h.assert_eq[String]("lib/a", data.file.path)
                h.assert_eq[String]("abc", data.file.sha)
                h.assert_eq[I64](3, data.file.size)
                h.assert_eq[String]("base64", data.file.encoding)
                h.assert_eq[String]("YWJj\n", data.file.content)
                h.assert_eq[String]("lickey_x", data.license.key)
                h.assert_eq[String]("licname_x", data.license.name)
              | ("other", let data: RepositoryLicense) =>
                h.assert_eq[String]("other", data.license.key)
                h.assert_true(data.license.url is None)
              | ("404", let e: req.UnexpectedStatus) =>
                _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
              | ("file", _) | ("other", _) | ("404", _) =>
                h.fail("Unexpected result for " + scenario)
              | (_, req.ConversionFailed) => None
              else h.fail("Expected a conversion error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
