use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ReleaseAssetTests
  fun tests(test: PonyTest) =>
    test(_TestFollowsNextPage[Asset](
      "release-assets/follows-next-page",
      "48368",
      JSONArray.push(_TestAssetJSON("first")).print(),
      JSONArray.push(_TestAssetJSON("second")).print(),
      "aname_first",
      "aname_second",
      {(asset: Asset): String => asset.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Asset] | req.RequestError)]
      =>
        GetReleaseAssets._apply_at(base_url, "o", "r", 123, creds)
      } val))
    test(_TestReleaseAssetWorkflow)
    test(_TestNullReleaseAssetUploader)
    test(_TestInvalidWriteTemplate[PaginatedList[Asset]](
      "release-assets/invalid-template/list",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Asset] | req.RequestError)]
      =>
        GetReleaseAssets._apply_at("https://invalid{", "o", "r", 123, creds)
      } val))
    test(_TestInvalidWriteTemplate[Asset](
      "release-assets/invalid-template/get",
      {(creds: req.Credentials): Promise[AssetOrError] =>
        GetReleaseAsset._apply_at("https://invalid{", "o", "r", 456, creds)
      } val))
    test(_TestInvalidWriteTemplate[Asset](
      "release-assets/invalid-template/repository",
      {(creds: req.Credentials): Promise[AssetOrError] =>
        try
          _ReleaseTestRepository("https://invalid{", creds)?
            .get_release_asset(456)
        else
          Promise[AssetOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[Asset](
      "release-assets/invalid-template/update",
      {(creds: req.Credentials): Promise[AssetOrError] =>
        UpdateReleaseAsset._apply_at("https://invalid{", "o", "r", 456, creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "release-assets/invalid-template/delete",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteReleaseAsset._apply_at("https://invalid{", "o", "r", 456, creds)
      } val))

class \nodoc\ _TestReleaseAssetWorkflow is UnitTest
  fun name(): String => "release-assets/get-update-delete"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48369"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_asset")?, sslctx)
    let repo = _ReleaseTestRepository(base_url, creds)?
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_asset\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /mock/releases/assets/456 HTTP/1.1\r\n") then
          _AssetWriteResponse(
            base_url + "/asset/returned", "old.tar.gz", "Old")
        elseif request.at("PATCH /asset/returned HTTP/1.1\r\n") and
          _TestWriteBodyMatches(
            request,
            """{"name":"new.tar.gz","label":"New label"}""")
        then
          _AssetWriteResponse(
            base_url + "/asset/updated", "new.tar.gz", "New label")
        elseif request.at("DELETE /asset/updated HTTP/1.1\r\n") then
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
          repo.get_release_asset(456)
            .next[None](_UpdateAndDeleteAsset~apply(h))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _AssetWriteResponse
  fun apply(url: String, name: String, label: String): String =>
    let data = _TestAssetJSON("x")
      .update("url", url)
      .update("name", name)
      .update("label", label)
      .print()
    "HTTP/1.1 200 OK\r\nContent-Length: " + data.size().string() +
      "\r\n\r\n" + consume data

primitive \nodoc\ _UpdateAndDeleteAsset
  fun apply(h: TestHelper, result: AssetOrError) =>
    match \exhaustive\ result
    | let asset: Asset =>
      h.assert_eq[String]("old.tar.gz", asset.name)
      match asset.label
      | let l: String => h.assert_eq[String]("Old", l)
      else h.fail("expected initial label")
      end
      asset.update("new.tar.gz", "New label")
        .next[None]({(updated_result: AssetOrError) =>
          match \exhaustive\ updated_result
          | let updated: Asset =>
            h.assert_eq[String]("new.tar.gz", updated.name)
            match updated.label
            | let l: String => h.assert_eq[String]("New label", l)
            else h.fail("expected updated label")
            end
            h.assert_eq[String]("old.tar.gz", asset.name)
            match asset.label
            | let l: String => h.assert_eq[String]("Old", l)
            else h.fail("expected original label unchanged")
            end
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

class \nodoc\ _TestNullReleaseAssetUploader is UnitTest
  fun name(): String => "release-assets/null-uploader"

  fun ref apply(h: TestHelper) =>
    let bad = _TestAssetJSON("bad").update("uploader", None)
    let data = JSONArray.push(_TestAssetJSON("ok")).push(bad)
    let p = Promise[(PaginatedList[Asset] | req.RequestError)]
    h.long_test(2_000_000_000)
    p.next[None]({(result: (PaginatedList[Asset] | req.RequestError)) =>
      h.assert_true(result is req.ConversionFailed)
      h.complete(true)
    })
    let converter = PaginatedListJSONConverter[Asset](AssetJSONConverter)
    PaginatedResultReceiver[Asset](p, converter)
      .success(JSONNav(data), "", _TestDummyCredentials(h))
