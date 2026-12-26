use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _DeletePackageTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[req.Deleted](
      "package-delete/invalid-org",
      "Organization cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteOrganizationPackage._apply_at(
          "https://example.invalid", "..", ContainerPackage, "n", creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "package-delete/invalid-name",
      "Package name cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteOrganizationPackageVersion._apply_at(
          "https://example.invalid", "o", NpmPackage, "", 7, creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "package-delete/template",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteOrganizationPackage._apply_at(
          "https://bad{", "o", MavenPackage, "n", creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "package-delete/version-template",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteOrganizationPackageVersion._apply_at(
          "https://bad{", "o", MavenPackage, "n", 7, creds)
      } val))
    for suffix in ["?a"; "#b"].values() do
      let url: String = "https://example.invalid/pkg" + suffix
      let kind = if suffix == "?a" then "query" else "fragment" end
      let msg = "Expected a package URL without a query or fragment"
      test(_TestInvalidPathSegmentError[req.Deleted](
        "package-delete/" + kind,
        msg,
        {(creds: req.Credentials): Promise[req.DeletedOrError] =>
          _PackageVersionTests.pkg(url, creds).delete()
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "package-delete/version-" + kind,
        msg,
        {(creds: req.Credentials): Promise[req.DeletedOrError] =>
          _PackageVersionTests.pkg(url, creds).delete_version(7)
        } val))
    end
    test(_TestPackageDeletion("48815", false, 204))
    test(_TestPackageDeletion("48816", true, 204))
    test(_TestPackageDeletion("48817", false, 404))
    test(_TestPackageDeletion("48818", true, 404))
    test(_TestPackageDeletion("48819", true, 200))

class \nodoc\ iso _TestPackageDeletion is UnitTest
  let _port: String
  let _version: Bool
  let _status: U16

  new iso create(port: String, version: Bool, status: U16) =>
    _port = port
    _version = version
    _status = status

  fun name(): String =>
    "package-delete/" +
      if _version then "version/" else "whole/" end + _status.string()

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_write")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let version = _version
    let status = _status
    let path: String =
      "/orgs/o/packages/container/cache%2Fpkg" +
        if version then "/versions/7" else "" end
    let responder: _Responder =
      {(request: String): String =>
        let empty =
          try (request.find("\r\n\r\n")? + 4).usize() == request.size()
          else false
          end
        if
          (not request.at("DELETE " + path + " HTTP/1.1\r\n")) or
          (not request.contains("\r\nauthorization: Bearer ghp_write\r\n")) or
          (not empty)
        then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 204 then
          "HTTP/1.1 204 No Content\r\n\r\n"
        else
          "HTTP/1.1 " + status.string() +
            " Response\r\nContent-Length: 4\r\n\r\noops"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, version, status) =>
          let p =
            if version then
              DeleteOrganizationPackageVersion._apply_at(
                url, "o", ContainerPackage, "cache/pkg", 7, creds)
            else
              DeleteOrganizationPackage._apply_at(
                url, "o", ContainerPackage, "cache/pkg", creds)
            end
          p.next[None]({(result: req.DeletedOrError) =>
            match result
            | req.Deleted if status == 204 => None
            | let e: req.UnexpectedStatus if status != 204 =>
              _TestAssertRequestError(
                h, req.UnexpectedStatus(status, "oops"), e)
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected an error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
