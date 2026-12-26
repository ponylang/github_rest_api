use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _PackageVersionTests
  fun tests(test: PonyTest) =>
    test(_TestPackageVersionFields)
    test(_TestPackageVersionTags)
    test(_TestInvalidPathSegmentError[PaginatedList[PackageVersion]](
      "package-versions/invalid-org",
      "Organization cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        GetOrganizationPackageVersions._apply_at(
          "https://example.invalid", "", ContainerPackage, "n", creds)
      } val))
    test(_TestInvalidPathSegmentError[PackageVersion](
      "package-versions/invalid-name",
      "Package name cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[PackageVersionOrError] =>
        GetOrganizationPackageVersion._apply_at(
          "https://example.invalid", "o", NpmPackage, ".", 1, creds)
      } val))
    test(_TestInvalidWriteTemplate[PackageVersion](
      "package-versions/template",
      {(creds: req.Credentials): Promise[PackageVersionOrError] =>
        GetOrganizationPackageVersion._apply_at(
          "https://bad{", "o", MavenPackage, "n", 1, creds)
      } val))
    test(_TestInvalidPathSegmentError[PaginatedList[PackageVersion]](
      "package-versions/query",
      "Expected a package URL without a query or fragment",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        _PackageVersionTests.pkg("https://example.invalid/pkg?q", creds)
          .get_versions()
      } val))
    test(_TestInvalidPathSegmentError[PackageVersion](
      "package-versions/fragment",
      "Expected a package URL without a query or fragment",
      {(creds: req.Credentials): Promise[PackageVersionOrError] =>
        _PackageVersionTests.pkg("https://example.invalid/pkg#part", creds)
          .get_version(1)
      } val))
    test(_TestFollowsNextPage[PackageVersion](
      "package-versions/follows-next-page",
      "48806",
      JSONArray.push(data("one")).print(),
      JSONArray.push(data("two")).print(),
      "one",
      "two",
      {(v: PackageVersion): String => v.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        _PackageVersionTests.pkg(base_url + "/pkg", creds)
          .get_versions()
      } val where authenticated = true))
    test(_TestPackageVersion("48807", 200))
    test(_TestPackageVersion("48808", 404))
    test(_TestPackageVersion("48809", 200 where malformed = true))

  fun pkg(url: String, creds: req.Credentials): OrganizationPackage =>
    OrganizationPackage(
      creds, 7, "different", "container", "public", url, "", "", "", None)

  fun data(name: String): JSONObject =>
    JSONObject
      .update("id", I64(4700500001))
      .update("name", name)
      .update("url", "api")
      .update("package_html_url", "package")
      .update("created_at", "created")
      .update("updated_at", "updated")

class \nodoc\ _TestPackageVersionFields is UnitTest
  fun name(): String => "package-versions/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _PackageVersionTests.data("sha256:abc")
    let creds = _TestDummyCredentials(h)
    let converter = PackageVersionJSONConverter
    let v = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](4700500001, v.id)
    h.assert_eq[String]("sha256:abc", v.name)
    h.assert_eq[String]("api", v.url)
    h.assert_eq[String]("package", v.package_html_url)
    h.assert_eq[String]("created", v.created_at)
    h.assert_eq[String]("updated", v.updated_at)
    h.assert_true(v.html_url is None)
    h.assert_true(v.deleted_at is None)
    h.assert_true(v.container_tags is None)
    let nul = obj.update("html_url", None).update("deleted_at", None)
    let blank = converter(JSONNav(nul), creds)?
    h.assert_true(blank.html_url is None)
    h.assert_true(blank.deleted_at is None)
    let full = obj.update("html_url", "web").update("deleted_at", "deleted")
    let deleted = converter(JSONNav(full), creds)?
    h.assert_eq[String]("web", deleted.html_url as String)
    h.assert_eq[String]("deleted", deleted.deleted_at as String)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "id"; "name"; "url"; "package_html_url"; "created_at"; "updated_at" ])
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("id", None); ("id", "123")
        ("name", None); ("name", true)
        ("url", None); ("url", true)
        ("package_html_url", None); ("package_html_url", true)
        ("created_at", None); ("created_at", true)
        ("updated_at", None); ("updated_at", true)
        ("html_url", true); ("deleted_at", I64(1)) ])

class \nodoc\ _TestPackageVersionTags is UnitTest
  fun name(): String => "package-versions/tags"

  fun ref apply(h: TestHelper) ? =>
    let obj = _PackageVersionTests.data("image")
    let creds = _TestDummyCredentials(h)
    let converter = PackageVersionJSONConverter
    let other = JSONObject.update("package_type", "npm")
    let blank = JSONObject.update("container", None)
    for value in [as JSONValue: None; other; blank].values() do
      let v = converter(JSONNav(obj.update("metadata", value)), creds)?
      h.assert_true(v.container_tags is None)
    end
    let empty = obj.update("metadata", _metadata(JSONArray))
    let untagged = converter(JSONNav(empty), creds)?
    h.assert_eq[USize](0, (untagged.container_tags as Array[String] val).size())
    let single = _metadata(JSONArray.push("20261226"))
    let image = converter(JSONNav(obj.update("metadata", single)), creds)?
    let one = image.container_tags as Array[String] val
    h.assert_eq[USize](1, one.size())
    h.assert_eq[String]("20261226", one(0)?)
    let tags = JSONArray.push("nightly").push("20261226")
    let full = obj.update("metadata", _metadata(tags))
    let tagged = converter(JSONNav(full), creds)?
    let result = tagged.container_tags as Array[String] val
    h.assert_eq[USize](2, result.size())
    h.assert_eq[String]("nightly", result(0)?)
    h.assert_eq[String]("20261226", result(1)?)
    _TestRejectsMalformed(
      h,
      converter,
      obj,
      [ ("metadata", "invalid")
        ("metadata", JSONObject.update("container", false))
        ("metadata", JSONObject.update("container", JSONObject))
        ("metadata", _metadata(None))
        ("metadata", _metadata("invalid"))
        ("metadata", _metadata(tags.push(false))) ])

  fun _metadata(tags: JSONValue): JSONObject =>
    JSONObject
      .update("package_type", "container")
      .update("container", JSONObject.update("tags", tags))

class \nodoc\ iso _TestPackageVersion is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "package-versions/" + _status.string() +
      if _malformed then "/malformed" else "" end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let status = _status
    let malformed = _malformed
    let responder: _Responder =
      {(request: String): String =>
        let path = "/orgs/o/packages/container/nightly%2Ftool/versions/"
        if not request.at("GET " + path + "4700500001 HTTP/1.1\r\n") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 404 then
          return "HTTP/1.1 404 Not Found\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _PackageVersionTests.data("sha256:abc")
        let body =
          if malformed then obj.update("metadata", false).print()
          else obj.print()
          end
        "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
          "\r\n\r\n" + consume body
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, malformed) =>
          GetOrganizationPackageVersion._apply_at(
            url, "o", ContainerPackage, "nightly/tool", 4700500001, creds)
            .next[None]({(result: PackageVersionOrError) =>
              match result
              | let v: PackageVersion
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("sha256:abc", v.name)
                h.assert_eq[I64](4700500001, v.id)
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status == 404 =>
                _TestAssertRequestError(h, req.UnexpectedStatus(404, "oops"), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
