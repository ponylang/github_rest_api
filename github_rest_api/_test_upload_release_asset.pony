use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _UploadAssetTests
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[Asset](
      "asset-upload/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[AssetOrError] =>
        UploadReleaseAsset._apply_at(
          "https://example.invalid", ".", "r", 5, "a", [U8(1)], creds)
      } val))
    test(_TestInvalidPathSegmentError[Asset](
      "asset-upload/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[AssetOrError] =>
        UploadReleaseAsset._apply_at(
          "https://example.invalid", "o", "..", 5, "a", [U8(1)], creds)
      } val))
    test(_TestInvalidWriteTemplate[Asset](
      "asset-upload/template",
      {(creds: req.Credentials): Promise[AssetOrError] =>
        UploadReleaseAsset._apply_at(
          "https://bad{", "o", "r", 5, "a", [U8(1)], creds)
      } val))
    _invalid(test, "id", "/releases/6/assets{?name,label}")
    _invalid(test, "missing", "/releases/5/assets")
    _invalid(test, "query", "?token=xyz/releases/5/assets{?name,label}")
    _invalid(test, "fragment", "#/releases/5/assets{?name,label}")
    _invalid(test, "variable", "/{name}/releases/5/assets{?name,label}")
    test(_TestUploadAsset("48772", 201))
    test(_TestUploadAsset("48773", 201 where empty = true))
    test(_TestUploadAsset("48774", 201 where malformed = true))
    test(_TestUploadAsset("48775", 307 where omit_label = true))
    test(_TestUploadAsset("48776", 308))
    test(_TestUploadAsset("48777", 302))
    test(_TestUploadAsset("48778", 422))
    test(_TestUploadAsset("48779", 200))

  fun _invalid(test: PonyTest, key: String, path: String) =>
    test(_TestInvalidPathSegmentError[Asset](
      "asset-upload/invalid-" + key,
      "Expected a release upload URL with the release ID and {?name,label}",
      {(creds: req.Credentials)(path): Promise[AssetOrError] =>
        try
          let obj = _TestReleaseJSON("x")
            .update("upload_url", "https://example.invalid" + path)
          ReleaseJSONConverter(JSONNav(obj), creds)?
            .upload_asset("x", [U8(1)])
        else
          Promise[AssetOrError] .> apply(req.ConversionFailed)
        end
      } val))

  fun release(url: String, creds: req.Credentials): Release ? =>
    let obj = _TestReleaseJSON("x")
      .update("upload_url", url + "/mock/releases/5/assets{?name,label}")
    ReleaseJSONConverter(JSONNav(obj), creds)?

class \nodoc\ iso _TestUploadAsset is UnitTest
  let _port: String
  let _status: U16
  let _empty: Bool
  let _malformed: Bool
  let _omit_label: Bool

  new iso create(
    port: String,
    status: U16,
    empty: Bool = false,
    malformed: Bool = false,
    omit_label: Bool = false)
  =>
    _port = port
    _status = status
    _empty = empty
    _malformed = malformed
    _omit_label = omit_label

  fun name(): String =>
    "asset-upload/" + _status.string() +
      if _empty then "/empty"
      elseif _malformed then "/malformed"
      else ""
      end

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_asset")?, sslctx)
    let url = _TestURL(_TestHost(), _port, "")
    let release = _UploadAssetTests.release(url, creds)?
    let bytes: Array[U8] val =
      if _empty then recover val Array[U8] end
      else [U8(0); 255; 13; 10; 13; 10; 128; 0]
      end
    let status = _status
    let malformed = _malformed
    let empty = _empty
    let omit = _omit_label
    let replay = (status == 307) or (status == 308)
    let body = String.from_array(bytes)
    let responder: _Responder =
      {(request: String): String =>
        let start: String =
          if empty then "POST /repos/o/r/releases/5/assets?name=x&label="
          elseif omit then "POST /repos/o/r/releases/5/assets?name=x"
          else "POST /mock/releases/5/assets?name=x&label=Y"
          end
        let rejected = "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        if not request.contains("\r\nauthorization: Bearer ghp_asset\r\n") or
          not request.contains(
            "\r\ncontent-type: application/octet-stream\r\n") or
          not request.contains(
            "\r\ncontent-length: " + body.size().string() + "\r\n")
        then
          return rejected
        end
        try
          if request.substring(request.find("\r\n\r\n")? + 4) != body then
            return rejected
          end
        else
          return rejected
        end
        if request.at(start + " HTTP/1.1\r\n") then
          if replay or (status == 302) then
            return "HTTP/1.1 " + status.string() + " Redirect\r\n" +
              "Location: /new\r\nContent-Length: 0\r\n\r\n"
          end
        elseif not (replay and request.at("POST /new HTTP/1.1\r\n")) then
          return rejected
        end
        if status == 422 then
          return "HTTP/1.1 422 Invalid\r\nContent-Length: 4\r\n\r\noops"
        end
        let code = if status == 200 then "200" else "201" end
        var obj = _TestAssetJSON("server")
        if malformed then obj = obj.update("uploader", None) end
        let json = obj.print()
        "HTTP/1.1 " + code + " Result\r\nContent-Length: " +
          json.size().string() + "\r\n\r\n" + consume json
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, status, replay, malformed) =>
          let p =
            if empty then
              UploadReleaseAsset._apply_at(
                url, "o", "r", 5, "x", bytes, creds, "")
            elseif omit then
              UploadReleaseAsset._apply_at(url, "o", "r", 5, "x", bytes, creds)
            else
              release.upload_asset("x", bytes, "Y")
            end
          p.next[None]({(result: AssetOrError) =>
            match result
            | let asset: Asset
              if ((status == 201) or replay) and not malformed
            =>
              h.assert_eq[String]("aname_server", asset.name)
            | req.ConversionFailed if malformed => None
            | let e: req.UnexpectedStatus
              if (status == 422) or (status == 302) or (status == 200)
            =>
              h.assert_eq[U16](status, e.status())
            | let e: req.RequestError => h.fail(e.message())
            else h.fail("expected a request error")
            end
            h.complete(true)
          })
        } val)
    h.dispose_when_done(listener)
