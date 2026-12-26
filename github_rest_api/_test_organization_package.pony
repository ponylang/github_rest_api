use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _OrganizationPackageTests
  fun tests(test: PonyTest) =>
    test(_TestOrganizationPackageFields)
    test(_TestPackageQueries)
    test(_TestInvalidPathSegmentError[PaginatedList[OrganizationPackage]](
      "org-packages/invalid-org",
      "Organization cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
      =>
        GetOrganizationPackages._apply_at(
          "https://example.invalid", ".", ContainerPackage, creds)
      } val))
    test(_TestInvalidPathSegmentError[OrganizationPackage](
      "org-packages/invalid-name",
      "Package name cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[OrganizationPackageOrError] =>
        GetOrganizationPackage._apply_at(
          "https://example.invalid", "o", NpmPackage, "..", creds)
      } val))
    test(_TestInvalidWriteTemplate[OrganizationPackage](
      "org-packages/template",
      {(creds: req.Credentials): Promise[OrganizationPackageOrError] =>
        GetOrganizationPackage._apply_at(
          "https://bad{", "o", MavenPackage, "n", creds)
      } val))
    test(_TestFollowsNextPage[OrganizationPackage](
      "org-packages/follows-next-page",
      "48796",
      JSONArray.push(data("one")).print(),
      JSONArray.push(data("two")).print(),
      "one",
      "two",
      {(pkg: OrganizationPackage): String => pkg.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
      =>
        GetOrganizationPackages._apply_at(
          base_url, "o", ContainerPackage, creds
          where visibility = PublicPackage)
      } val where authenticated = true))
    test(_TestOrganizationPackage("48797", 200))
    test(_TestOrganizationPackage("48798", 401))
    test(_TestOrganizationPackage("48799", 200 where malformed = true))

  fun data(name: String): JSONObject =>
    JSONObject
      .update("id", I64(4700500000))
      .update("name", name)
      .update("package_type", "container")
      .update("visibility", "public")
      .update("url", "api")
      .update("html_url", "web")
      .update("created_at", "created")
      .update("updated_at", "updated")

class \nodoc\ _TestPackageQueries is UnitTest
  fun name(): String => "org-packages/queries"

  fun ref apply(h: TestHelper) =>
    h.assert_eq[String]("container", ContainerPackage.query_value())
    h.assert_eq[String]("docker", DockerPackage.query_value())
    h.assert_eq[String]("maven", MavenPackage.query_value())
    h.assert_eq[String]("npm", NpmPackage.query_value())
    h.assert_eq[String]("nuget", NuGetPackage.query_value())
    h.assert_eq[String]("rubygems", RubyGemsPackage.query_value())
    h.assert_eq[String]("internal", InternalPackage.query_value())
    h.assert_eq[String]("private", PrivatePackage.query_value())
    h.assert_eq[String]("public", PublicPackage.query_value())

class \nodoc\ _TestOrganizationPackageFields is UnitTest
  fun name(): String => "org-packages/fields"

  fun ref apply(h: TestHelper) ? =>
    let obj = _OrganizationPackageTests.data("nightly/tool")
    let creds = _TestDummyCredentials(h)
    let converter = OrganizationPackageJSONConverter
    let pkg = converter(JSONNav(obj), creds)?
    h.assert_eq[I64](4700500000, pkg.id)
    h.assert_eq[String]("nightly/tool", pkg.name)
    h.assert_eq[String]("container", pkg.package_type)
    h.assert_eq[String]("public", pkg.visibility)
    h.assert_eq[String]("api", pkg.url)
    h.assert_eq[String]("web", pkg.html_url)
    h.assert_eq[String]("created", pkg.created_at)
    h.assert_eq[String]("updated", pkg.updated_at)
    h.assert_true(pkg.version_count is None)
    let newer = obj
      .update("package_type", "future")
      .update("visibility", "restricted")
    let unknown = converter(JSONNav(newer), creds)?
    h.assert_eq[String]("future", unknown.package_type)
    h.assert_eq[String]("restricted", unknown.visibility)
    let nul = converter(JSONNav(obj.update("version_count", None)), creds)?
    h.assert_true(nul.version_count is None)
    let single = obj.update("version_count", I64(5000000000))
    let result = converter(JSONNav(single), creds)?
    h.assert_eq[I64](5000000000, result.version_count as I64)
    _TestRequiredFields(
      h,
      converter,
      obj,
      [ "id"; "name"; "package_type"; "visibility"; "url"; "html_url"
        "created_at"; "updated_at" ])
    _TestRejectsMalformed(
      h, converter, single, [("version_count", "0"); ("id", None)])

class \nodoc\ iso _TestOrganizationPackage is UnitTest
  let _port: String
  let _status: U16
  let _malformed: Bool

  new iso create(port: String, status: U16, malformed: Bool = false) =>
    _port = port
    _status = status
    _malformed = malformed

  fun name(): String =>
    "org-packages/" + _status.string() +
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
        let line = "GET /orgs/o/packages/container/nightly%2Ftool HTTP/1.1\r\n"
        if not request.at(line) or request.contains("\r\nauthorization:") then
          return "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
        if status == 401 then
          return "HTTP/1.1 401 Unauthorized\r\nContent-Length: 4\r\n\r\noops"
        end
        let obj = _OrganizationPackageTests.data("nightly/tool")
        let body =
          if malformed then obj.update("version_count", false).print()
          else obj.update("version_count", I64(0)).print()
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
          GetOrganizationPackage._apply_at(
            url, "o", ContainerPackage, "nightly/tool", creds)
            .next[None]({(result: OrganizationPackageOrError) =>
              match result
              | let pkg: OrganizationPackage
                if (status == 200) and not malformed
              =>
                h.assert_eq[String]("nightly/tool", pkg.name)
                try
                  h.assert_eq[I64](0, pkg.version_count as I64)
                else
                  h.fail("missing version count")
                end
              | req.ConversionFailed if malformed => None
              | let e: req.UnexpectedStatus if status == 401 =>
                _TestAssertRequestError(h, req.UnexpectedStatus(401, "oops"), e)
              | let e: req.RequestError => h.fail(e.message())
              else h.fail("expected a request error")
              end
              h.complete(true)
            })
        } val)
    h.dispose_when_done(listener)
