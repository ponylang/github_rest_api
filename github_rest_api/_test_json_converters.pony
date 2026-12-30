use "json"
use "pony_test"
use "net"
use req = "request"

primitive \nodoc\ _TestDummyCredentials
  fun apply(h: TestHelper): req.Credentials =>
    req.Credentials(
      TCPConnectAuth(h.env.root) where ssl_ctx' = recover val SSLContext end)

primitive \nodoc\ _TestRequiredFields
  """
  Checks that `base` converts, then that removing any one of the `required`
  keys from it makes the converter raise. If `base` itself does not convert,
  the converter raises on every removal for an unrelated reason, and the
  removal checks pass without testing anything.
  """
  fun apply[A: Any #share](
    h: TestHelper,
    converter: req.JSONConverter[A],
    base: JSONObject,
    required: Array[String] val)
  =>
    let creds = _TestDummyCredentials(h)
    try
      converter(JSONNav(base), creds)?
    else
      h.fail("base fixture should convert")
      return
    end
    for field in required.values() do
      try
        converter(JSONNav(base.remove(field)), creds)?
        h.fail("converter should have raised for missing field " + field)
      end
    end

primitive \nodoc\ _TestAssertOptionalString
  """
  Fails the test unless `actual` is `expected`: the same string, or both
  `None`.
  """
  fun apply(
    h: (TestHelper | PropertyHelper),
    expected: (String | None),
    actual: (String | None),
    what: String)
  =>
    match \exhaustive\ (expected, actual)
    | (let e: String, let a: String) => h.assert_eq[String](e, a, what)
    | (None, None) => None
    | (let e: String, None) => h.fail(what + ": expected " + e + ", got None")
    | (None, let a: String) => h.fail(what + ": expected None, got " + a)
    end

class \nodoc\ _TestGitPersonJSONConverterPreservesValues is UnitTest
  fun name(): String => "git-person-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let name_val: String val = "name_" + b
        let email_val: String val = "email_" + b
        let obj = JSONObject
          .update("name", name_val)
          .update("email", email_val)
        let json = JSONNav(obj)
        try
          let person = GitPersonJSONConverter(json, creds)?
          h.assert_eq[String](name_val, person.name)
          h.assert_eq[String](email_val, person.email)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGitPersonJSONConverterMissingField is UnitTest
  fun name(): String => "git-person-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestGitPersonJSON("test")
    let required: Array[String] val = ["name"; "email"]
    _TestRequiredFields(h, GitPersonJSONConverter, base, required)

class \nodoc\ _TestLicenseJSONConverterPreservesValues is UnitTest
  fun name(): String => "license-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, nulls, h)(creds) =>
        let b: String val = base.clone()
        let node_id_val: String val = "node_id_" + b
        let name_val: String val = "name_" + b
        let key_val: String val = "key_" + b
        let spdx_id_val: (String | None) =
          if nulls then None else "spdx_id_" + b end
        let url_val: (String | None) = if nulls then None else "url_" + b end
        let obj = JSONObject
          .update("node_id", node_id_val)
          .update("name", name_val)
          .update("key", key_val)
          .update("spdx_id", spdx_id_val)
          .update("url", url_val)
        let json = JSONNav(obj)
        try
          let license = LicenseJSONConverter(json, creds)?
          h.assert_eq[String](node_id_val, license.node_id)
          h.assert_eq[String](name_val, license.name)
          h.assert_eq[String](key_val, license.key)
          _TestAssertOptionalString(h, spdx_id_val, license.spdx_id, "spdx_id")
          _TestAssertOptionalString(h, url_val, license.url, "url")
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestLicenseJSONConverterMissingField is UnitTest
  fun name(): String => "license-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestLicenseJSON("test")
    let required: Array[String] val =
      ["node_id"; "name"; "key"; "spdx_id"; "url"]
    _TestRequiredFields(h, LicenseJSONConverter, base, required)

class \nodoc\ _TestCommitFileJSONConverterPreservesValues is UnitTest
  fun name(): String => "commit-file-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let sha_val: String val = "sha_" + b
        let status_val: String val = "status_" + b
        let filename_val: String val = "filename_" + b
        let obj = JSONObject
          .update("sha", sha_val)
          .update("status", status_val)
          .update("filename", filename_val)
        let json = JSONNav(obj)
        try
          let file = CommitFileJSONConverter(json, creds)?
          h.assert_eq[String](sha_val, file.sha)
          h.assert_eq[String](status_val, file.status)
          h.assert_eq[String](filename_val, file.filename)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestPullRequestFileJSONConverterPreservesValues is UnitTest
  fun name(): String => "pull-request-file-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let filename_val: String val = "filename_" + b
        let status_val: String val = "status_" + b
        let obj = JSONObject
          .update("filename", filename_val)
          .update("status", status_val)
        let json = JSONNav(obj)
        try
          let file = PullRequestFileJSONConverter(json, creds)?
          h.assert_eq[String](status_val, file.status)
          h.assert_eq[String](filename_val, file.filename)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestPullRequestFileJSONConverterMissingField is UnitTest
  fun name(): String => "pull-request-file-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = JSONObject
      .update("filename", "filename_test")
      .update("status", "added")
    let required: Array[String] val = ["filename"; "status"]
    _TestRequiredFields(h, PullRequestFileJSONConverter, base, required)

class \nodoc\ _TestPullRequestFileJSONConverterInvalidStatus is UnitTest
  fun name(): String => "pull-request-file-json-converter/invalid-status"

  fun ref apply(h: TestHelper) =>
    let base = JSONObject
      .update("filename", "a.pony")
      .update("status", "added")
    let invalid: Array[(String, JSONValue)] val =
      [ ("status", None); ("status", I64(123)); ("status", F64(1.5))
        ("status", true); ("status", JSONObject); ("status", JSONArray) ]
    _TestRejectsMalformed(h, PullRequestFileJSONConverter, base, invalid)

class \nodoc\ _TestCommitFileJSONConverterMissingField is UnitTest
  fun name(): String => "commit-file-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestCommitFileJSON("test")
    let required: Array[String] val = ["sha"; "status"; "filename"]
    _TestRequiredFields(h, CommitFileJSONConverter, base, required)

class \nodoc\ _TestGistChangeStatusJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "gist-change-status-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all3[I64, I64, I64](
      recover val Generators.i64() end,
      recover val Generators.i64() end,
      recover val Generators.i64() end)(
      {(additions, deletions, total, h)(creds) =>
        let obj = JSONObject
          .update("additions", additions)
          .update("deletions", deletions)
          .update("total", total)
        let json = JSONNav(obj)
        try
          let status = GistChangeStatusJSONConverter(json, creds)?
          h.assert_eq[I64](additions, status.additions)
          h.assert_eq[I64](deletions, status.deletions)
          h.assert_eq[I64](total, status.total)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGistChangeStatusJSONConverterMissingField is UnitTest
  fun name(): String =>
    "gist-change-status-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base =
      JSONObject
        .update("additions", I64(3))
        .update("deletions", I64(2))
        .update("total", I64(5))
    let required: Array[String] val = ["additions"; "deletions"; "total"]
    _TestRequiredFields(h, GistChangeStatusJSONConverter, base, required)

primitive \nodoc\ _TestUserJSON
  """
  Builds a valid User JSON object for testing converters that nest a User.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("login", "login_" + b)
      .update("id", I64(1))
      .update("node_id", "unode_" + b)
      .update("avatar_url", "avatar_" + b)
      .update("gravatar_id", "gravatar_" + b)
      .update("url", "uurl_" + b)
      .update("html_url", "uhurl_" + b)
      .update("followers_url", "furl_" + b)
      .update("following_url", "fourl_" + b)
      .update("gists_url", "gurl_" + b)
      .update("starred_url", "surl_" + b)
      .update("subscriptions_url", "suburl_" + b)
      .update("organizations_url", "ourl_" + b)
      .update("repos_url", "rurl_" + b)
      .update("events_url", "eurl_" + b)
      .update("received_events_url", "reurl_" + b)
      .update("type", "User")
      .update("site_admin", false)

primitive \nodoc\ _TestGitPersonJSON
  """
  Builds a valid GitPerson JSON object for testing converters that nest a
  GitPerson.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("name", "name_" + b)
      .update("email", "email_" + b)

primitive \nodoc\ _TestCommitFileJSON
  """
  Builds a valid CommitFile JSON object for testing converters that nest a
  CommitFile.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("sha", "sha_" + b)
      .update("status", "status_" + b)
      .update("filename", "filename_" + b)

primitive \nodoc\ _TestGitCommitJSON
  """
  Builds a valid GitCommit JSON object for testing converters that nest a
  GitCommit.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("author", _TestGitPersonJSON(b))
      .update("committer", _TestGitPersonJSON(b))
      .update("message", "message_" + b)
      .update("url", "gcurl_" + b)

primitive \nodoc\ _TestLabelJSON
  """
  Builds a valid Label JSON object for testing converters that nest a Label.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("id", I64(42))
      .update("node_id", "lnid_" + b)
      .update("url", "lurl_" + b)
      .update("name", "lname_" + b)
      .update("color", "lcolor_" + b)
      .update("default", false)
      .update("description", "ldesc_" + b)

primitive \nodoc\ _TestIssuePullRequestJSON
  """
  Builds a valid IssuePullRequest JSON object for testing converters that
  nest an IssuePullRequest.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("url", "prurl_" + b)
      .update("html_url", "prhtml_" + b)
      .update("diff_url", "prdiff_" + b)
      .update("patch_url", "prpatch_" + b)
      .update("merged_at", "prmerged_" + b)

class \nodoc\ _TestLabelJSONConverterPreservesValues is UnitTest
  fun name(): String => "label-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, desc_is_null, h)(creds) =>
        let b: String val = base.clone()
        let id_val: I64 = 42
        let node_id_val: String val = "nid_" + b
        let url_val: String val = "url_" + b
        let name_val: String val = "name_" + b
        let color_val: String val = "color_" + b
        let desc_val: String val = "desc_" + b
        var obj = JSONObject
          .update("id", id_val)
          .update("node_id", node_id_val)
          .update("url", url_val)
          .update("name", name_val)
          .update("color", color_val)
          .update("default", false)
        if desc_is_null then
          obj = obj.update("description", None)
        else
          obj = obj.update("description", desc_val)
        end
        let json = JSONNav(obj)
        try
          let lbl = LabelJSONConverter(json, creds)?
          h.assert_eq[I64](id_val, lbl.id)
          h.assert_eq[String](node_id_val, lbl.node_id)
          h.assert_eq[String](url_val, lbl.url)
          h.assert_eq[String](name_val, lbl.name)
          h.assert_eq[String](color_val, lbl.color)
          h.assert_false(lbl.default, "default should be false")
          if desc_is_null then
            match \exhaustive\ lbl.description
            | None => None
            | let _: String =>
              h.fail("description should be None")
            end
          else
            match \exhaustive\ lbl.description
            | let s: String =>
              h.assert_eq[String](desc_val, s)
            | None =>
              h.fail("description should be String")
            end
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestLabelJSONConverterMissingField is UnitTest
  fun name(): String => "label-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestLabelJSON("test")
    let required: Array[String] val =
      ["id"; "node_id"; "url"; "name"; "color"; "default"; "description"]
    _TestRequiredFields(h, LabelJSONConverter, base, required)

class \nodoc\ _TestIssuePRJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "issue-pull-request-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, merged_is_null, h)(creds) =>
        let b: String val = base.clone()
        let url_val: String val = "url_" + b
        let html_url_val: String val = "html_" + b
        let diff_url_val: String val = "diff_" + b
        let patch_url_val: String val = "patch_" + b
        let merged_val: String val = "merged_" + b
        var obj = JSONObject
          .update("url", url_val)
          .update("html_url", html_url_val)
          .update("diff_url", diff_url_val)
          .update("patch_url", patch_url_val)
        if merged_is_null then
          obj = obj.update("merged_at", None)
        else
          obj = obj.update("merged_at", merged_val)
        end
        let json = JSONNav(obj)
        try
          let ipr =
            IssuePullRequestJSONConverter(json, creds)?
          h.assert_eq[String](url_val, ipr.url)
          h.assert_eq[String](html_url_val, ipr.html_url)
          h.assert_eq[String](diff_url_val, ipr.diff_url)
          h.assert_eq[String](patch_url_val, ipr.patch_url)
          if merged_is_null then
            match \exhaustive\ ipr.merged_at
            | None => None
            | let _: String =>
              h.fail("merged_at should be None")
            end
          else
            match \exhaustive\ ipr.merged_at
            | let s: String =>
              h.assert_eq[String](merged_val, s)
            | None =>
              h.fail("merged_at should be String")
            end
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestIssuePRJSONConverterMissingField is UnitTest
  fun name(): String => "issue-pull-request-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestIssuePullRequestJSON("test")
    let required: Array[String] val =
      ["url"; "html_url"; "diff_url"; "patch_url"]
    _TestRequiredFields(h, IssuePullRequestJSONConverter, base, required)

class \nodoc\ _TestIssuePRJSONConverterAbsentMergedAt is UnitTest
  fun name(): String => "issue-pull-request-json-converter/absent-merged-at"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    let absent_obj = _TestIssuePullRequestJSON("test").remove("merged_at")
    try
      let pr = IssuePullRequestJSONConverter(JSONNav(absent_obj), creds)?
      h.assert_eq[String]("prurl_test", pr.url)
      h.assert_eq[String]("prhtml_test", pr.html_url)
      h.assert_eq[String]("prdiff_test", pr.diff_url)
      h.assert_eq[String]("prpatch_test", pr.patch_url)
      h.assert_true(pr.merged_at is None, "absent merged_at should be None")
    else
      h.fail("converter should succeed when merged_at is absent")
    end

class \nodoc\ _TestIssuePRJSONConverterInvalidMergedAt is UnitTest
  fun name(): String => "issue-pull-request-json-converter/invalid-merged-at"

  fun ref apply(h: TestHelper) =>
    let creds = _TestDummyCredentials(h)
    let base = _TestIssuePullRequestJSON("test")
    let invalid: Array[JSONValue] val =
      [I64(123); F64(1.5); true; JSONObject; JSONArray]
    for bad in invalid.values() do
      let obj = base.update("merged_at", bad)
      try
        IssuePullRequestJSONConverter(JSONNav(obj), creds)?
        h.fail("converter should raise for invalid merged_at type")
      end
    end

class \nodoc\ _TestAssetJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "asset-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, label_is_null, h)(creds) =>
        let b: String val = base.clone()
        let id_val: I64 = 42
        let node_id_val: String val = "nid_" + b
        let name_val: String val = "name_" + b
        let label_val: String val = "label_" + b
        let ct_val: String val = "ct_" + b
        let state_val: String val = "state_" + b
        let size_val: I64 = 1024
        let dl_val: I64 = 99
        let ca_val: String val = "ca_" + b
        let ua_val: String val = "ua_" + b
        let url_val: String val = "url_" + b
        let bd_val: String val = "bd_" + b
        let uploader_obj = _TestUserJSON(b)
        var obj = JSONObject
          .update("id", id_val)
          .update("node_id", node_id_val)
          .update("name", name_val)
          .update("uploader", uploader_obj)
          .update("content_type", ct_val)
          .update("state", state_val)
          .update("size", size_val)
          .update("download_count", dl_val)
          .update("created_at", ca_val)
          .update("updated_at", ua_val)
          .update("url", url_val)
          .update("browser_download_url", bd_val)
        if label_is_null then
          obj = obj.update("label", None)
        else
          obj = obj.update("label", label_val)
        end
        let json = JSONNav(obj)
        try
          let asset = AssetJSONConverter(json, creds)?
          h.assert_eq[I64](id_val, asset.id)
          h.assert_eq[String](node_id_val, asset.node_id)
          h.assert_eq[String](name_val, asset.name)
          h.assert_eq[String](ct_val, asset.content_type)
          h.assert_eq[String](state_val, asset.state)
          h.assert_eq[I64](size_val, asset.size)
          h.assert_eq[I64](dl_val, asset.download_count)
          h.assert_eq[String](ca_val, asset.created_at)
          h.assert_eq[String](ua_val, asset.updated_at)
          h.assert_eq[String](url_val, asset.url)
          h.assert_eq[String](
            bd_val, asset.browser_download_url)
          h.assert_eq[String](
            "login_" + b, asset.uploader.login)
          h.assert_eq[I64](I64(1), asset.uploader.id)
          if label_is_null then
            match \exhaustive\ asset.label
            | None => None
            | let _: String =>
              h.fail("label should be None")
            end
          else
            match \exhaustive\ asset.label
            | let s: String =>
              h.assert_eq[String](label_val, s)
            | None =>
              h.fail("label should be String")
            end
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestAssetJSONConverterMissingField is UnitTest
  fun name(): String =>
    "asset-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestAssetJSON("test")
    let required: Array[String] val =
      [ "id"; "node_id"; "name"; "label"; "uploader"; "content_type"; "state"
        "size"; "download_count"; "created_at"; "updated_at"; "url"
        "browser_download_url" ]
    _TestRequiredFields(h, AssetJSONConverter, base, required)

class \nodoc\ _TestGistFileJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "gist-file-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, lang_is_null, h)(creds) =>
        let b: String val = base.clone()
        let fn_val: String val = "fn_" + b
        let ct_val: String val = "ct_" + b
        let lang_val: String val = "lang_" + b
        let raw_val: String val = "raw_" + b
        let size_val: I64 = 256
        let content_val: String val = "content_" + b
        let encoding_val: String val = "utf-8"
        var obj = JSONObject
          .update("filename", fn_val)
          .update("type", ct_val)
          .update("raw_url", raw_val)
          .update("size", size_val)
          .update("content", content_val)
          .update("encoding", encoding_val)
          .update("truncated", false)
        if lang_is_null then
          obj = obj.update("language", None)
        else
          obj = obj.update("language", lang_val)
        end
        let json = JSONNav(obj)
        try
          let gf = GistFileJSONConverter(json, creds)?
          h.assert_eq[String](fn_val, gf.filename)
          h.assert_eq[String](ct_val, gf.content_type)
          h.assert_eq[String](raw_val, gf.raw_url)
          h.assert_eq[I64](size_val, gf.size)
          match \exhaustive\ gf.content
          | let s: String =>
            h.assert_eq[String](content_val, s)
          | None =>
            h.fail("content should be String")
          end
          match \exhaustive\ gf.encoding
          | let s: String =>
            h.assert_eq[String](encoding_val, s)
          | None =>
            h.fail("encoding should be String")
          end
          match \exhaustive\ gf.truncated
          | let t: Bool =>
            h.assert_false(t, "truncated should be false")
          | None =>
            h.fail("truncated should be Bool")
          end
          if lang_is_null then
            match \exhaustive\ gf.language
            | None => None
            | let _: String =>
              h.fail("language should be None")
            end
          else
            match \exhaustive\ gf.language
            | let s: String =>
              h.assert_eq[String](lang_val, s)
            | None =>
              h.fail("language should be String")
            end
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGistFileJSONConverterMissingField is UnitTest
  fun name(): String =>
    "gist-file-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestGistFileJSON("test")
    let required: Array[String] val =
      ["filename"; "type"; "language"; "raw_url"; "size"]
    _TestRequiredFields(h, GistFileJSONConverter, base, required)

class \nodoc\ _TestGistFileJSONConverterAbsentOptionalFields is UnitTest
  fun name(): String =>
    "gist-file-json-converter/absent-optional-fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = JSONObject
          .update("filename", "fn_" + b)
          .update("type", "ct_" + b)
          .update("language", "lang_" + b)
          .update("raw_url", "raw_" + b)
          .update("size", I64(100))
        let json = JSONNav(obj)
        try
          let gf = GistFileJSONConverter(json, creds)?
          h.assert_eq[String]("fn_" + b, gf.filename)
          h.assert_eq[String]("ct_" + b, gf.content_type)
          h.assert_eq[I64](I64(100), gf.size)
          match \exhaustive\ gf.content
          | None => None
          | let _: String =>
            h.fail("content should be None")
          end
          match \exhaustive\ gf.encoding
          | None => None
          | let _: String =>
            h.fail("encoding should be None")
          end
          match \exhaustive\ gf.truncated
          | None => None
          | let _: Bool =>
            h.fail("truncated should be None")
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGitCommitJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "git-commit-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let message_val: String val = "message_" + b
        let url_val: String val = "gcurl_" + b
        let obj = JSONObject
          .update("author", _TestGitPersonJSON(b))
          .update("committer", _TestGitPersonJSON(b))
          .update("message", message_val)
          .update("url", url_val)
        let json = JSONNav(obj)
        try
          let gc = GitCommitJSONConverter(json, creds)?
          h.assert_eq[String](
            "name_" + b, gc.author.name)
          h.assert_eq[String](
            "email_" + b, gc.author.email)
          h.assert_eq[String](
            "name_" + b, gc.committer.name)
          h.assert_eq[String](
            "email_" + b, gc.committer.email)
          h.assert_eq[String](message_val, gc.message)
          h.assert_eq[String](url_val, gc.url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGitCommitJSONConverterMissingField is UnitTest
  fun name(): String =>
    "git-commit-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestGitCommitJSON("test")
    let required: Array[String] val = ["author"; "committer"; "message"; "url"]
    _TestRequiredFields(h, GitCommitJSONConverter, base, required)

primitive \nodoc\ _TestCommitJSON
  """
  Builds a valid commit JSON object, holding one changed file, whose string
  field values end in `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("sha", "sha_" + b)
      .update("files", JSONArray.push(_TestCommitFileJSON(b)))
      .update("commit", _TestGitCommitJSON(b))
      .update("url", "url_" + b)
      .update("html_url", "html_" + b)
      .update("comments_url", "curl_" + b)

class \nodoc\ _TestCommitJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "commit-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let sha_val: String val = "sha_" + b
        let url_val: String val = "url_" + b
        let html_url_val: String val = "html_" + b
        let comments_url_val: String val = "curl_" + b
        let obj = JSONObject
          .update("sha", sha_val)
          .update(
            "files",
            JSONArray.push(_TestCommitFileJSON(b)))
          .update("commit", _TestGitCommitJSON(b))
          .update("url", url_val)
          .update("html_url", html_url_val)
          .update("comments_url", comments_url_val)
        let json = JSONNav(obj)
        try
          let c = CommitJSONConverter(json, "", creds)?
          h.assert_eq[String](sha_val, c.sha)
          h.assert_eq[USize](1, c.files.results.size())
          try
            h.assert_eq[String]("sha_" + b, c.files.results(0)?.sha)
            h.assert_eq[String]("status_" + b, c.files.results(0)?.status)
            h.assert_eq[String]("filename_" + b, c.files.results(0)?.filename)
          else
            h.fail(
              "files array access raised an error")
          end
          h.assert_true(
            c.files.next_page() is None, "files should have no next page")
          h.assert_true(
            c.files.prev_page() is None, "files should have no previous page")
          h.assert_eq[String](
            "name_" + b, c.git_commit.author.name)
          h.assert_eq[String](
            "email_" + b,
            c.git_commit.author.email)
          h.assert_eq[String](
            "message_" + b, c.git_commit.message)
          h.assert_eq[String](
            "gcurl_" + b, c.git_commit.url)
          h.assert_eq[String](url_val, c.url)
          h.assert_eq[String](
            html_url_val, c.html_url)
          h.assert_eq[String](
            comments_url_val, c.comments_url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestCommitJSONConverterMissingField is UnitTest
  fun name(): String =>
    "commit-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestCommitJSON("test")
    let required: Array[String] val =
      ["sha"; "files"; "commit"; "url"; "html_url"; "comments_url"]
    _TestRequiredFields(h, _TestCommitJSONConverterNoLink, base, required)

primitive \nodoc\ _TestCommitJSONConverterNoLink is req.JSONConverter[Commit]
  """
  Adapts `CommitJSONConverter` to `req.JSONConverter[Commit]` by passing an
  empty `Link` header.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Commit ? =>
    CommitJSONConverter(json, "", creds)?

class \nodoc\ _TestIssueJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "issue-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all3[String, Bool, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end,
      recover val Generators.bool() end)(
      {(base, state_is_null, body_is_null, h)(creds) =>
        let b: String val = base.clone()
        let url_val: String val = "url_" + b
        let repo_url_val: String val = "rurl_" + b
        let labels_url_val: String val = "lsurl_" + b
        let cmnts_url_val: String val = "curl_" + b
        let events_url_val: String val = "evurl_" + b
        let html_url_val: String val = "html_" + b
        let id_val: I64 = 7358712786
        let number_val: I64 = 42
        let title_val: String val = "title_" + b
        let state_val: String val = "state_" + b
        let body_val: String val = "body_" + b
        var obj = JSONObject
          .update("url", url_val)
          .update("repository_url", repo_url_val)
          .update("labels_url", labels_url_val)
          .update("comments_url", cmnts_url_val)
          .update("events_url", events_url_val)
          .update("html_url", html_url_val)
          .update("id", id_val)
          .update("number", number_val)
          .update("title", title_val)
          .update("user", _TestUserJSON(b))
          .update(
            "labels",
            JSONArray.push(_TestLabelJSON(b)))
          .update(
            "pull_request",
            _TestIssuePullRequestJSON(b))
        if state_is_null then
          obj = obj.update("state", None)
        else
          obj = obj.update("state", state_val)
        end
        if body_is_null then
          obj = obj.update("body", None)
        else
          obj = obj.update("body", body_val)
        end
        let json = JSONNav(obj)
        try
          let issue =
            IssueJSONConverter(json, creds)?
          h.assert_eq[String](url_val, issue.url)
          h.assert_eq[String](
            repo_url_val, issue.repository_url)
          h.assert_eq[String](
            labels_url_val, issue.labels_url)
          h.assert_eq[String](
            cmnts_url_val, issue.comments_url)
          h.assert_eq[String](
            events_url_val, issue.events_url)
          h.assert_eq[String](
            html_url_val, issue.html_url)
          h.assert_eq[I64](id_val, issue.id)
          h.assert_eq[I64](number_val, issue.number)
          h.assert_eq[String](title_val, issue.title)
          h.assert_eq[String](
            "login_" + b, issue.user.login)
          h.assert_eq[USize](1, issue.labels.size())
          try
            h.assert_eq[String](
              "lname_" + b, issue.labels(0)?.name)
          else
            h.fail(
              "labels array access raised an error")
          end
          if state_is_null then
            match \exhaustive\ issue.state
            | None => None
            | let _: String =>
              h.fail("state should be None")
            end
          else
            match \exhaustive\ issue.state
            | let s: String =>
              h.assert_eq[String](state_val, s)
            | None =>
              h.fail("state should be String")
            end
          end
          if body_is_null then
            match \exhaustive\ issue.body
            | None => None
            | let _: String =>
              h.fail("body should be None")
            end
          else
            match \exhaustive\ issue.body
            | let s: String =>
              h.assert_eq[String](body_val, s)
            | None =>
              h.fail("body should be String")
            end
          end
          match \exhaustive\ issue.pull_request
          | let pr: IssuePullRequest =>
            h.assert_eq[String](
              "prurl_" + b, pr.url)
            h.assert_eq[String](
              "prhtml_" + b, pr.html_url)
          | None =>
            h.fail(
              "pull_request should be present")
          end
        else
          h.fail("converter raised an error")
        end
      })?

primitive \nodoc\ _TestLicenseJSON
  """
  Builds a valid License JSON object for testing converters that
  nest a License.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("node_id", "licnid_" + b)
      .update("name", "licname_" + b)
      .update("key", "lickey_" + b)
      .update("spdx_id", "licspdx_" + b)
      .update("url", "licurl_" + b)

primitive \nodoc\ _TestGistFileJSON
  """
  Builds a fully-populated GistFile JSON object for testing
  converters that nest a GistFile. Includes all optional fields
  (content, encoding, truncated).
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("filename", "gfn_" + b)
      .update("type", "gftype_" + b)
      .update("language", "gflang_" + b)
      .update("raw_url", "gfraw_" + b)
      .update("size", I64(512))
      .update("content", "gfcontent_" + b)
      .update("encoding", "utf-8")
      .update("truncated", false)

primitive \nodoc\ _TestRepositoryJSON
  """
  Builds a complete valid Repository JSON object for testing
  RepositoryJSONConverter. Includes all required and optional
  fields with non-null values.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("id", I64(1))
      .update("node_id", "rnid_" + b)
      .update("name", "rname_" + b)
      .update("full_name", "rfull_" + b)
      .update("description", "rdesc_" + b)
      .update("owner", _TestUserJSON(b))
      .update("private", false)
      .update("fork", false)
      .update("created_at", "rca_" + b)
      .update("pushed_at", "rpa_" + b)
      .update("updated_at", "rua_" + b)
      .update("homepage", "rhome_" + b)
      .update("default_branch", "rdb_" + b)
      .update("organization", _TestUserJSON(b))
      .update("size", I64(100))
      .update("forks", I64(5))
      .update("forks_count", I64(5))
      .update("network_count", I64(10))
      .update("open_issues", I64(3))
      .update("open_issues_count", I64(3))
      .update("stargazers_count", I64(50))
      .update("subscribers_count", I64(20))
      .update("watchers", I64(50))
      .update("watchers_count", I64(50))
      .update("language", "rlang_" + b)
      .update("license", _TestLicenseJSON(b))
      .update("archived", false)
      .update("disabled", false)
      .update("has_issues", true)
      .update("has_pages", false)
      .update("has_projects", true)
      .update("has_wiki", true)
      .update("url", "rurl_" + b)
      .update("html_url", "rhurl_" + b)
      .update("archive_url", "rarchive_" + b)
      .update("assignees_url", "rassignees_" + b)
      .update("blobs_url", "rblobs_" + b)
      .update("branches_url", "rbranches_" + b)
      .update("comments_url", "rcomments_" + b)
      .update("commits_url", "rcommits_" + b)
      .update("compare_url", "rcompare_" + b)
      .update("contents_url", "rcontents_" + b)
      .update("contributors_url", "rcontribs_" + b)
      .update("deployments_url", "rdeploys_" + b)
      .update("downloads_url", "rdownloads_" + b)
      .update("events_url", "revents_" + b)
      .update("forks_url", "rforks_" + b)
      .update("git_commits_url", "rgcommits_" + b)
      .update("git_refs_url", "rgrefs_" + b)
      .update("git_tags_url", "rgtags_" + b)
      .update("issue_comment_url", "ricomment_" + b)
      .update("issue_events_url", "rievents_" + b)
      .update("issues_url", "rissues_" + b)
      .update("keys_url", "rkeys_" + b)
      .update("labels_url", "rlabels_" + b)
      .update("languages_url", "rlangs_" + b)
      .update("merges_url", "rmerges_" + b)
      .update("milestones_url", "rmilestones_" + b)
      .update("notifications_url", "rnotifs_" + b)
      .update("pulls_url", "rpulls_" + b)
      .update("releases_url", "rreleases_" + b)
      .update("stargazers_url", "rstargazers_" + b)
      .update("statuses_url", "rstatuses_" + b)
      .update("subscribers_url", "rsubs_" + b)
      .update(
        "subscription_url",
        "rsubscription_" + b)
      .update("tags_url", "rtags_" + b)
      .update("trees_url", "rtrees_" + b)
      .update("clone_url", "rclone_" + b)
      .update("git_url", "rgit_" + b)
      .update("mirror_url", "rmirror_" + b)
      .update("ssh_url", "rssh_" + b)
      .update("svn_url", "rsvn_" + b)

primitive \nodoc\ _TestGistJSON
  """
  Builds a complete valid Gist JSON object for testing
  GistJSONConverter. Sets comments_enabled to false (not the
  default) so preserves-values can verify the explicit value and
  absent-optional can verify the default.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("id", "gid_" + b)
      .update("node_id", "gnid_" + b)
      .update("description", "gdesc_" + b)
      .update("public", true)
      .update("owner", _TestUserJSON(b))
      .update(
        "files",
        JSONObject.update(
          "file1_" + b, _TestGistFileJSON(b)))
      .update("comments", I64(5))
      .update("comments_enabled", false)
      .update("truncated", false)
      .update("created_at", "gca_" + b)
      .update("updated_at", "gua_" + b)
      .update("url", "gurl_" + b)
      .update("html_url", "ghurl_" + b)
      .update("forks_url", "gforksurl_" + b)
      .update("commits_url", "gcommitsurl_" + b)
      .update("comments_url", "gcommentsurl_" + b)
      .update("git_pull_url", "gpullurl_" + b)
      .update("git_push_url", "gpushurl_" + b)

class \nodoc\ _TestIssueJSONConverterMissingField is UnitTest
  fun name(): String =>
    "issue-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base =
      JSONObject
        .update("url", "url_test")
        .update("repository_url", "rurl_test")
        .update("labels_url", "lsurl_test")
        .update("comments_url", "curl_test")
        .update("events_url", "evurl_test")
        .update("html_url", "html_test")
        .update("id", I64(7358712786))
        .update("number", I64(42))
        .update("title", "title_test")
        .update("user", _TestUserJSON("test"))
        .update("state", "open")
        .update("body", "body_test")
        .update("labels", JSONArray.push(_TestLabelJSON("test")))
    let required: Array[String] val =
      [ "url"; "repository_url"; "labels_url"; "comments_url"; "events_url"
        "html_url"; "id"; "number"; "title"; "user"; "state"; "body"; "labels" ]
    _TestRequiredFields(h, IssueJSONConverter, base, required)

class \nodoc\ _TestIssueJSONConverterInvalidID is UnitTest
  fun name(): String => "issue-json-converter/invalid-id"

  fun ref apply(h: TestHelper) =>
    let base = _IssueWriteResponse.json("https://example.com", "open")
    let invalid: Array[(String, JSONValue)] val =
      [ ("id", None); ("id", "7358712786"); ("id", F64(1.5))
        ("id", true); ("id", JSONObject); ("id", JSONArray) ]
    _TestRejectsMalformed(h, IssueJSONConverter, base, invalid)

class \nodoc\ _TestIssueJSONConverterAbsentPullRequest is UnitTest
  fun name(): String =>
    "issue-json-converter/absent-pull-request"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = JSONObject
          .update("url", "url_" + b)
          .update("repository_url", "rurl_" + b)
          .update("labels_url", "lsurl_" + b)
          .update("comments_url", "curl_" + b)
          .update("events_url", "evurl_" + b)
          .update("html_url", "html_" + b)
          .update("id", I64(7358712786))
          .update("number", I64(42))
          .update("title", "title_" + b)
          .update("user", _TestUserJSON(b))
          .update("state", "open")
          .update("body", "body_" + b)
          .update(
            "labels",
            JSONArray.push(_TestLabelJSON(b)))
        let json = JSONNav(obj)
        try
          let issue =
            IssueJSONConverter(json, creds)?
          match \exhaustive\ issue.pull_request
          | None => None
          | let _: IssuePullRequest =>
            h.fail(
              "pull_request should be None")
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestRepoJSONConverterPreservesValues
  is UnitTest
  fun name(): String =>
    "repo-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, USize](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.usize(0, 15) end)(
      {(base, mask, h)(creds) =>
        let b: String val = base.clone()
        var obj = _TestRepositoryJSON(b)
        if (mask and 1) != 0 then
          obj = obj.update("description", None)
        end
        if (mask and 2) != 0 then
          obj = obj.update("homepage", None)
        end
        if (mask and 4) != 0 then
          obj = obj.update("language", None)
        end
        if (mask and 8) != 0 then
          obj = obj.update("mirror_url", None)
        end
        let json = JSONNav(obj)
        try
          let repo =
            RepositoryJSONConverter(json, creds)?
          h.assert_eq[I64](I64(1), repo.id)
          h.assert_eq[String](
            "rnid_" + b, repo.node_id)
          h.assert_eq[String](
            "rname_" + b, repo.name)
          h.assert_eq[String](
            "rfull_" + b, repo.full_name)
          if (mask and 1) != 0 then
            match \exhaustive\ repo.description
            | None => None
            | let _: String =>
              h.fail(
                "description should be None")
            end
          else
            match \exhaustive\ repo.description
            | let s: String =>
              h.assert_eq[String](
                "rdesc_" + b, s)
            | None =>
              h.fail(
                "description should be String")
            end
          end
          h.assert_eq[String](
            "login_" + b, repo.owner.login)
          h.assert_false(
            repo.private,
            "private should be false")
          h.assert_false(
            repo.fork,
            "fork should be false")
          h.assert_eq[String](
            "rca_" + b, repo.created_at)
          h.assert_eq[String](
            "rpa_" + b, repo.pushed_at)
          h.assert_eq[String](
            "rua_" + b, repo.updated_at)
          if (mask and 2) != 0 then
            match \exhaustive\ repo.homepage
            | None => None
            | let _: String =>
              h.fail("homepage should be None")
            end
          else
            match \exhaustive\ repo.homepage
            | let s: String =>
              h.assert_eq[String](
                "rhome_" + b, s)
            | None =>
              h.fail(
                "homepage should be String")
            end
          end
          h.assert_eq[String](
            "rdb_" + b, repo.default_branch)
          match \exhaustive\ repo.organization
          | let u: User =>
            h.assert_eq[String](
              "login_" + b, u.login)
          | None =>
            h.fail(
              "organization should be present")
          end
          h.assert_eq[I64](I64(100), repo.size)
          h.assert_eq[I64](I64(5), repo.forks)
          h.assert_eq[I64](
            I64(5), repo.forks_count)
          match \exhaustive\ repo.network_count
          | let n: I64 =>
            h.assert_eq[I64](I64(10), n)
          | None =>
            h.fail(
              "network_count should be present")
          end
          h.assert_eq[I64](
            I64(3), repo.open_issues)
          h.assert_eq[I64](
            I64(3), repo.open_issues_count)
          h.assert_eq[I64](
            I64(50), repo.stargazers_count)
          match \exhaustive\ repo.subscribers_count
          | let n: I64 =>
            h.assert_eq[I64](I64(20), n)
          | None =>
            h.fail(
              "subscribers_count should be " +
                "present")
          end
          h.assert_eq[I64](
            I64(50), repo.watchers)
          h.assert_eq[I64](
            I64(50), repo.watchers_count)
          if (mask and 4) != 0 then
            match \exhaustive\ repo.language
            | None => None
            | let _: String =>
              h.fail("language should be None")
            end
          else
            match \exhaustive\ repo.language
            | let s: String =>
              h.assert_eq[String](
                "rlang_" + b, s)
            | None =>
              h.fail(
                "language should be String")
            end
          end
          match \exhaustive\ repo.license
          | let l: License =>
            h.assert_eq[String](
              "lickey_" + b, l.key)
          | None =>
            h.fail("license should be present")
          end
          h.assert_false(
            repo.archived,
            "archived should be false")
          h.assert_false(
            repo.disabled,
            "disabled should be false")
          h.assert_true(
            repo.has_issues,
            "has_issues should be true")
          h.assert_false(
            repo.has_pages,
            "has_pages should be false")
          h.assert_true(
            repo.has_projects,
            "has_projects should be true")
          h.assert_true(
            repo.has_wiki,
            "has_wiki should be true")
          h.assert_eq[String](
            "rurl_" + b, repo.url)
          h.assert_eq[String](
            "rhurl_" + b, repo.html_url)
          h.assert_eq[String](
            "rarchive_" + b,
            repo.archive_url)
          h.assert_eq[String](
            "rassignees_" + b,
            repo.assignees_url)
          h.assert_eq[String](
            "rblobs_" + b, repo.blobs_url)
          h.assert_eq[String](
            "rbranches_" + b,
            repo.branches_url)
          h.assert_eq[String](
            "rcomments_" + b,
            repo.comments_url)
          h.assert_eq[String](
            "rcommits_" + b,
            repo.commits_url)
          h.assert_eq[String](
            "rcompare_" + b,
            repo.compare_url)
          h.assert_eq[String](
            "rcontents_" + b,
            repo.contents_url)
          h.assert_eq[String](
            "rcontribs_" + b,
            repo.contributors_url)
          h.assert_eq[String](
            "rdeploys_" + b,
            repo.deployments_url)
          h.assert_eq[String](
            "rdownloads_" + b,
            repo.downloads_url)
          h.assert_eq[String](
            "revents_" + b,
            repo.events_url)
          h.assert_eq[String](
            "rforks_" + b, repo.forks_url)
          h.assert_eq[String](
            "rgcommits_" + b,
            repo.git_commits_url)
          h.assert_eq[String](
            "rgrefs_" + b,
            repo.git_refs_url)
          h.assert_eq[String](
            "rgtags_" + b,
            repo.git_tags_url)
          h.assert_eq[String](
            "ricomment_" + b,
            repo.issue_comment_url)
          h.assert_eq[String](
            "rievents_" + b,
            repo.issue_events_url)
          h.assert_eq[String](
            "rissues_" + b, repo.issues_url)
          h.assert_eq[String](
            "rkeys_" + b, repo.keys_url)
          h.assert_eq[String](
            "rlabels_" + b, repo.labels_url)
          h.assert_eq[String](
            "rlangs_" + b,
            repo.languages_url)
          h.assert_eq[String](
            "rmerges_" + b, repo.merges_url)
          h.assert_eq[String](
            "rmilestones_" + b,
            repo.milestones_url)
          h.assert_eq[String](
            "rnotifs_" + b,
            repo.notifications_url)
          h.assert_eq[String](
            "rpulls_" + b, repo.pulls_url)
          h.assert_eq[String](
            "rreleases_" + b,
            repo.releases_url)
          h.assert_eq[String](
            "rstargazers_" + b,
            repo.stargazers_url)
          h.assert_eq[String](
            "rstatuses_" + b,
            repo.statuses_url)
          h.assert_eq[String](
            "rsubs_" + b,
            repo.subscribers_url)
          h.assert_eq[String](
            "rsubscription_" + b,
            repo.subscription_url)
          h.assert_eq[String](
            "rtags_" + b, repo.tags_url)
          h.assert_eq[String](
            "rtrees_" + b, repo.trees_url)
          h.assert_eq[String](
            "rclone_" + b, repo.clone_url)
          h.assert_eq[String](
            "rgit_" + b, repo.git_url)
          if (mask and 8) != 0 then
            match \exhaustive\ repo.mirror_url
            | None => None
            | let _: String =>
              h.fail(
                "mirror_url should be None")
            end
          else
            match \exhaustive\ repo.mirror_url
            | let s: String =>
              h.assert_eq[String](
                "rmirror_" + b, s)
            | None =>
              h.fail(
                "mirror_url should be String")
            end
          end
          h.assert_eq[String](
            "rssh_" + b, repo.ssh_url)
          h.assert_eq[String](
            "rsvn_" + b, repo.svn_url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestRepoJSONConverterMissingField
  is UnitTest
  fun name(): String =>
    "repo-json-converter/missing-field"

  fun _required_fields(): Array[String] val =>
    recover val
      [ "id"; "node_id"; "name"; "full_name"
        "description"; "owner"
        "private"; "fork"
        "created_at"; "pushed_at"
        "updated_at"; "homepage"
        "default_branch"
        "size"; "forks"; "forks_count"
        "open_issues"; "open_issues_count"
        "stargazers_count"
        "watchers"; "watchers_count"
        "language"
        "archived"; "disabled"
        "has_issues"
        "has_pages"; "has_projects"
        "has_wiki"
        "url"; "html_url"
        "archive_url"; "assignees_url"
        "blobs_url"; "branches_url"
        "comments_url"; "commits_url"
        "compare_url"; "contents_url"
        "contributors_url"
        "deployments_url"
        "downloads_url"; "events_url"
        "forks_url"; "git_commits_url"
        "git_refs_url"; "git_tags_url"
        "issue_comment_url"
        "issue_events_url"
        "issues_url"; "keys_url"
        "labels_url"; "languages_url"
        "merges_url"; "milestones_url"
        "notifications_url"; "pulls_url"
        "releases_url"; "stargazers_url"
        "statuses_url"; "subscribers_url"
        "subscription_url"; "tags_url"
        "trees_url"
        "clone_url"; "git_url"
        "mirror_url"; "ssh_url"; "svn_url" ]
    end

  fun ref apply(h: TestHelper) =>
    let base = _TestRepositoryJSON("test")
    _TestRequiredFields(h, RepositoryJSONConverter, base, _required_fields())

class \nodoc\ _TestRepoJSONConverterAbsentOptionalFields
  is UnitTest
  fun name(): String =>
    "repo-json-converter/absent-optional-fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val
        Generators.ascii_printable(1, 20)
      end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestRepositoryJSON(b)
          .remove("organization")
          .remove("license")
          .remove("network_count")
          .remove("subscribers_count")
        let json = JSONNav(obj)
        try
          let repo =
            RepositoryJSONConverter(json, creds)?
          match \exhaustive\ repo.organization
          | None => None
          | let _: User =>
            h.fail(
              "organization should be None")
          end
          match \exhaustive\ repo.license
          | None => None
          | let _: License =>
            h.fail("license should be None")
          end
          match \exhaustive\ repo.network_count
          | None => None
          | let _: I64 =>
            h.fail(
              "network_count should be None")
          end
          match \exhaustive\ repo.subscribers_count
          | None => None
          | let _: I64 =>
            h.fail(
              "subscribers_count should be " +
                "None")
          end
          h.assert_eq[String](
            "rname_" + b, repo.name)
          h.assert_eq[I64](I64(1), repo.id)
          h.assert_eq[String](
            "rurl_" + b, repo.url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGistJSONConverterPreservesValues
  is UnitTest
  fun name(): String =>
    "gist-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val
        Generators.ascii_printable(1, 20)
      end,
      recover val Generators.bool() end)(
      {(base, desc_is_null, h)(creds) =>
        let b: String val = base.clone()
        var obj = _TestGistJSON(b)
        if desc_is_null then
          obj = obj.update("description", None)
        end
        let json = JSONNav(obj)
        try
          let gist =
            GistJSONConverter(json, creds)?
          h.assert_eq[String](
            "gid_" + b, gist.id)
          h.assert_eq[String](
            "gnid_" + b, gist.node_id)
          if desc_is_null then
            match \exhaustive\ gist.description
            | None => None
            | let _: String =>
              h.fail(
                "description should be None")
            end
          else
            match \exhaustive\ gist.description
            | let s: String =>
              h.assert_eq[String](
                "gdesc_" + b, s)
            | None =>
              h.fail(
                "description should be String")
            end
          end
          h.assert_true(
            gist.public,
            "public should be true")
          h.assert_eq[USize](
            1, gist.files.size())
          try
            h.assert_eq[String](
              "file1_" + b,
              gist.files(0)?._1)
            h.assert_eq[String](
              "gfn_" + b,
              gist.files(0)?._2.filename)
          else
            h.fail(
              "files array access raised error")
          end
          h.assert_eq[I64](
            I64(5), gist.comments)
          h.assert_false(
            gist.comments_enabled,
            "comments_enabled should be false")
          h.assert_false(
            gist.truncated,
            "truncated should be false")
          h.assert_eq[String](
            "gca_" + b, gist.created_at)
          h.assert_eq[String](
            "gua_" + b, gist.updated_at)
          h.assert_eq[String](
            "gurl_" + b, gist.url)
          h.assert_eq[String](
            "ghurl_" + b, gist.html_url)
          h.assert_eq[String](
            "gforksurl_" + b,
            gist.forks_url)
          h.assert_eq[String](
            "gcommitsurl_" + b,
            gist.commits_url)
          h.assert_eq[String](
            "gcommentsurl_" + b,
            gist.comments_url)
          h.assert_eq[String](
            "gpullurl_" + b,
            gist.git_pull_url)
          h.assert_eq[String](
            "gpushurl_" + b,
            gist.git_push_url)
          match \exhaustive\ gist.owner
          | let u: User =>
            h.assert_eq[String](
              "login_" + b, u.login)
          | None =>
            h.fail("owner should be present")
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGistJSONConverterMissingField
  is UnitTest
  fun name(): String =>
    "gist-json-converter/missing-field"

  fun _required_fields(): Array[String] val =>
    recover val
      [ "id"; "node_id"; "description"
        "public"; "files"; "comments"
        "truncated"
        "created_at"; "updated_at"
        "url"; "html_url"; "forks_url"
        "commits_url"; "comments_url"
        "git_pull_url"; "git_push_url" ]
    end

  fun ref apply(h: TestHelper) =>
    let base = _TestGistJSON("test")
    _TestRequiredFields(h, GistJSONConverter, base, _required_fields())

class \nodoc\ _TestGistJSONConverterAbsentOptionalFields
  is UnitTest
  fun name(): String =>
    "gist-json-converter/absent-optional-fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val
        Generators.ascii_printable(1, 20)
      end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestGistJSON(b)
          .remove("owner")
          .remove("comments_enabled")
        let json = JSONNav(obj)
        try
          let gist =
            GistJSONConverter(json, creds)?
          match \exhaustive\ gist.owner
          | None => None
          | let _: User =>
            h.fail("owner should be None")
          end
          h.assert_true(
            gist.comments_enabled,
            "comments_enabled should default " +
              "to true")
          h.assert_eq[String](
            "gid_" + b, gist.id)
          h.assert_eq[String](
            "gurl_" + b, gist.url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestStringOrNoneReturnsString
  is UnitTest
  fun name(): String =>
    "string-or-none/returns-string"

  fun ref apply(h: TestHelper) ? =>
    h.for_all[String](
      recover val
        Generators.ascii_printable(1, 20)
      end)(
      {(base, h) =>
        let b: String val = base.clone()
        let obj = JSONObject.update("key", b)
        let json = JSONNav(obj)
        try
          match \exhaustive\ JSONNavUtil.string_or_none(
            json("key"))?
          | let s: String =>
            h.assert_eq[String](b, s)
          | None =>
            h.fail(
              "should return String, not None")
          end
        else
          h.fail(
            "string_or_none raised an error")
        end
      })?

class \nodoc\ _TestStringOrNoneReturnsNone
  is UnitTest
  fun name(): String =>
    "string-or-none/returns-none"

  fun ref apply(h: TestHelper) ? =>
    let obj = JSONObject.update("key", None)
    let json = JSONNav(obj)
    match \exhaustive\ JSONNavUtil.string_or_none(
      json("key"))?
    | None => None
    | let _: String =>
      h.fail(
        "should return None for null value")
    end

class \nodoc\ _TestStringOrNoneRaisesOnInvalid
  is UnitTest
  fun name(): String =>
    "string-or-none/raises-on-invalid"

  fun ref apply(h: TestHelper) ? =>
    h.for_all[I64](
      recover val Generators.i64() end)(
      {(value, h) =>
        let obj =
          JSONObject.update("key", value)
        let json = JSONNav(obj)
        try
          JSONNavUtil.string_or_none(
            json("key"))?
          h.fail(
            "should raise for I64 value " +
              value.string())
        end
      })?
    // Missing key should also raise
    let empty = JSONObject
    let json = JSONNav(empty)
    try
      JSONNavUtil.string_or_none(
        json("missing"))?
      h.fail("should raise for missing key")
    end

class \nodoc\ _TestJSONTypeStringAllArms is UnitTest
  fun name(): String =>
    "json-type-string/all-arms"

  fun ref apply(h: TestHelper) =>
    let obj = JSONObject.update("a", "b")
    let arr = JSONArray.push("x")
    let nav =
      JSONNav(
        JSONObject
          .update("obj", obj)
          .update("arr", arr)
          .update("str", "hello")
          .update("i64", I64(42))
          .update("f64", F64(3.14))
          .update("bool", true)
          .update("null", None))
    h.assert_eq[String](
      obj.print(),
      req.JSONTypeString(nav("obj")))
    h.assert_eq[String](
      arr.print(),
      req.JSONTypeString(nav("arr")))
    h.assert_eq[String](
      "hello",
      req.JSONTypeString(nav("str")))
    h.assert_eq[String](
      I64(42).string(),
      req.JSONTypeString(nav("i64")))
    h.assert_eq[String](
      F64(3.14).string(),
      req.JSONTypeString(nav("f64")))
    h.assert_eq[String](
      "true",
      req.JSONTypeString(nav("bool")))
    h.assert_eq[String](
      "null",
      req.JSONTypeString(nav("null")))
    h.assert_eq[String](
      "JSONNotFound",
      req.JSONTypeString(nav("missing")))

class \nodoc\ _TestJSONTypeStringI64Property
  is UnitTest
  fun name(): String =>
    "json-type-string/i64-property"

  fun ref apply(h: TestHelper) ? =>
    h.for_all[I64](
      recover val Generators.i64() end)(
      {(value, h) =>
        let obj =
          JSONObject.update("k", value)
        let json = JSONNav(obj)
        h.assert_eq[String](
          value.string(),
          req.JSONTypeString(json("k")))
      })?

primitive \nodoc\ _TestAssetJSON
  """
  Builds a valid Asset JSON object for testing converters that nest an Asset.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("id", I64(7))
      .update("node_id", "anid_" + b)
      .update("name", "aname_" + b)
      .update("label", "alabel_" + b)
      .update("uploader", _TestUserJSON(b))
      .update("content_type", "act_" + b)
      .update("state", "astate_" + b)
      .update("size", I64(10))
      .update("download_count", I64(3))
      .update("created_at", "aca_" + b)
      .update("updated_at", "aua_" + b)
      .update("url", "aurl_" + b)
      .update("browser_download_url", "abd_" + b)

primitive \nodoc\ _TestIssueCommentObjectJSON
  """
  Builds a valid issue comment JSON object whose field values end in `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("body", "body_" + b)
      .update("url", "url_" + b)
      .update("html_url", "html_" + b)
      .update("issue_url", "issue_" + b)

primitive \nodoc\ _TestPullRequestBaseJSON
  """
  Builds a valid pull request base JSON object whose string field values end
  in `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("label", "plabel_" + b)
      .update("ref", "pref_" + b)
      .update("sha", "psha_" + b)
      .update("user", _TestUserJSON(b))
      .update("repo", _TestRepositoryJSON(b))

primitive \nodoc\ _TestPullRequestJSON
  """
  Builds a valid pull request JSON object whose string field values end in `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("number", I64(12))
      .update("title", "ptitle_" + b)
      .update("body", "pbody_" + b)
      .update("state", "pstate_" + b)
      .update("labels", JSONArray.push(_TestLabelJSON(b)))
      .update("base", _TestPullRequestBaseJSON(b))
      .update("url", "purl_" + b)
      .update("html_url", "phtml_" + b)
      .update("comments_url", "pcomments_" + b)

primitive \nodoc\ _TestReleaseJSON
  """
  Builds a valid release JSON object whose string field values end in `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("id", I64(5))
      .update("node_id", "rnid_" + b)
      .update("author", _TestUserJSON(b))
      .update("tag_name", "rtag_" + b)
      .update("target_commitish", "rtarget_" + b)
      .update("name", "rname_" + b)
      .update("body", "rbody_" + b)
      .update("draft", true)
      .update("prerelease", false)
      .update("created_at", "rca_" + b)
      .update("published_at", "rpa_" + b)
      .update("assets", JSONArray.push(_TestAssetJSON(b)))
      .update("url", "rurl_" + b)
      .update("assets_url", "rassets_" + b)
      .update("upload_url", "rupload_" + b)
      .update("html_url", "rhtml_" + b)
      .update("tarball_url", "rtar_" + b)
      .update("zipball_url", "rzip_" + b)

class \nodoc\ _TestUserJSONConverterPreservesValues is UnitTest
  fun name(): String => "user-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, site_admin, h)(creds) =>
        let b: String val = base.clone()
        // The flag also switches gravatar_id between a string and null.
        let gravatar: (String | None) =
          if site_admin then None else "gravatar_" + b end
        let obj =
          _TestUserJSON(b)
            .update("id", I64(77))
            .update("gravatar_id", gravatar)
            .update("type", "type_" + b)
            .update("site_admin", site_admin)
        try
          let user = UserJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[String]("login_" + b, user.login)
          h.assert_eq[I64](77, user.id)
          h.assert_eq[String]("unode_" + b, user.node_id)
          h.assert_eq[String]("avatar_" + b, user.avatar_url)
          _TestAssertOptionalString(
            h, gravatar, user.gravatar_id, "gravatar_id")
          h.assert_eq[String]("uurl_" + b, user.url)
          h.assert_eq[String]("uhurl_" + b, user.html_url)
          h.assert_eq[String]("furl_" + b, user.followers_url)
          h.assert_eq[String]("fourl_" + b, user.following_url)
          h.assert_eq[String]("gurl_" + b, user.gists_url)
          h.assert_eq[String]("surl_" + b, user.starred_url)
          h.assert_eq[String]("suburl_" + b, user.subscriptions_url)
          h.assert_eq[String]("ourl_" + b, user.organizations_url)
          h.assert_eq[String]("rurl_" + b, user.repos_url)
          h.assert_eq[String]("eurl_" + b, user.events_url)
          h.assert_eq[String]("reurl_" + b, user.received_events_url)
          h.assert_eq[String]("type_" + b, user.user_type)
          h.assert_eq[Bool](site_admin, user.site_admin)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestUserJSONConverterMissingField is UnitTest
  fun name(): String => "user-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let required: Array[String] val =
      [ "login"; "id"; "node_id"; "avatar_url"; "gravatar_id"; "url"
        "html_url"; "followers_url"; "following_url"; "gists_url"
        "starred_url"; "subscriptions_url"; "organizations_url"; "repos_url"
        "events_url"; "received_events_url"; "type"; "site_admin" ]
    _TestRequiredFields(h, UserJSONConverter, _TestUserJSON("test"), required)

class \nodoc\ _TestReleaseJSONConverterPreservesValues is UnitTest
  fun name(): String => "release-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, nulls, h)(creds) =>
        let b: String val = base.clone()
        let name: (String | None) = if nulls then None else "rname_" + b end
        let body: (String | None) = if nulls then None else "rbody_" + b end
        let published: (String | None) =
          if nulls then None else "rpa_" + b end
        let tarball: (String | None) = if nulls then None else "rtar_" + b end
        let zipball: (String | None) = if nulls then None else "rzip_" + b end
        let obj =
          _TestReleaseJSON(b)
            .update("name", name)
            .update("body", body)
            .update("published_at", published)
            .update("tarball_url", tarball)
            .update("zipball_url", zipball)
        try
          let release = ReleaseJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[I64](5, release.id)
          h.assert_eq[String]("rnid_" + b, release.node_id)
          h.assert_eq[String]("login_" + b, release.author.login)
          h.assert_eq[String]("rtag_" + b, release.tag_name)
          h.assert_eq[String]("rtarget_" + b, release.target_commitish)
          _TestAssertOptionalString(h, name, release.name, "name")
          _TestAssertOptionalString(h, body, release.body, "body")
          h.assert_eq[Bool](true, release.draft)
          h.assert_eq[Bool](false, release.prerelease)
          h.assert_eq[String]("rca_" + b, release.created_at)
          _TestAssertOptionalString(
            h, published, release.published_at, "published_at")
          h.assert_eq[USize](1, release.assets.size())
          h.assert_eq[String]("aname_" + b, release.assets(0)?.name)
          h.assert_eq[String]("rurl_" + b, release.url)
          h.assert_eq[String]("rassets_" + b, release.assets_url)
          h.assert_eq[String]("rupload_" + b, release.upload_url)
          h.assert_eq[String]("rhtml_" + b, release.html_url)
          _TestAssertOptionalString(
            h, tarball, release.tarball_url, "tarball_url")
          _TestAssertOptionalString(
            h, zipball, release.zipball_url, "zipball_url")
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestReleaseJSONConverterMissingField is UnitTest
  fun name(): String => "release-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let required: Array[String] val =
      [ "id"; "node_id"; "author"; "tag_name"; "target_commitish"; "name"
        "draft"; "prerelease"; "created_at"; "published_at"; "assets"; "url"
        "assets_url"; "upload_url"; "html_url"; "tarball_url"; "zipball_url" ]
    _TestRequiredFields(
      h, ReleaseJSONConverter, _TestReleaseJSON("test"), required)

class \nodoc\ _TestPullRequestJSONConverterPreservesValues is UnitTest
  fun name(): String => "pull-request-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, body_is_null, h)(creds) =>
        let b: String val = base.clone()
        let obj =
          if body_is_null then
            _TestPullRequestJSON(b).update("body", None)
          else
            _TestPullRequestJSON(b)
          end
        try
          let merged_at: String val = "merged_" + b
          let json = JSONNav(obj.update("merged_at", merged_at))
          let pr = PullRequestJSONConverter(json, creds)?
          _TestAssertOptionalString(h, merged_at, pr.merged_at, "merged_at")
          h.assert_eq[I64](12, pr.number)
          h.assert_eq[String]("ptitle_" + b, pr.title)
          match \exhaustive\ pr.body
          | let s: String =>
            if body_is_null then h.fail("body should be None") end
            h.assert_eq[String]("pbody_" + b, s)
          | None =>
            if not body_is_null then h.fail("body should be a String") end
          end
          h.assert_eq[String]("pstate_" + b, pr.state)
          h.assert_eq[USize](1, pr.labels.size())
          h.assert_eq[String]("lname_" + b, pr.labels(0)?.name)
          h.assert_eq[String]("plabel_" + b, pr.base.label)
          h.assert_eq[String]("purl_" + b, pr.url)
          h.assert_eq[String]("phtml_" + b, pr.html_url)
          h.assert_eq[String]("purl_" + b + "/files", pr.files_url)
          h.assert_eq[String]("pcomments_" + b, pr.comments_url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestPullRequestMergeTimestamp is UnitTest
  fun name(): String => "pull-request-json-converter/merge-timestamp"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = _TestPullRequestJSON("test")
    let pr = PullRequestJSONConverter(JSONNav(obj), creds)?
    h.assert_true(pr.merged_at is None, "absent merged_at")
    let json = JSONNav(obj.update("merged_at", None))
    let unmerged = PullRequestJSONConverter(json, creds)?
    h.assert_true(unmerged.merged_at is None, "null merged_at")
    let empty = JSONNav(obj.update("merged_at", ""))
    let result = PullRequestJSONConverter(empty, creds)?
    _TestAssertOptionalString(h, "", result.merged_at, "empty merged_at")
    let manual =
      PullRequest(
        creds,
        pr.number,
        pr.title,
        pr.body,
        pr.state,
        pr.labels,
        pr.base,
        pr.url,
        pr.html_url,
        pr.comments_url)
    h.assert_true(manual.merged_at is None, "default merged_at")

    let invalid: Array[JSONValue] val =
      [I64(123); F64(1.5); true; JSONObject; JSONArray]
    for bad in invalid.values() do
      try
        PullRequestJSONConverter(JSONNav(obj.update("merged_at", bad)), creds)?
        h.fail("converter should raise for invalid merged_at type")
      end
    end

class \nodoc\ _TestPullRequestJSONConverterMissingField is UnitTest
  fun name(): String => "pull-request-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let required: Array[String] val =
      [ "number"; "title"; "body"; "state"; "labels"; "base"; "url"
        "html_url"; "comments_url" ]
    _TestRequiredFields(
      h, PullRequestJSONConverter, _TestPullRequestJSON("test"), required)

class \nodoc\ _TestPullRequestBaseJSONConverterPreservesValues is UnitTest
  fun name(): String => "pull-request-base-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        try
          let prb =
            PullRequestBaseJSONConverter(
              JSONNav(_TestPullRequestBaseJSON(b)), creds)?
          h.assert_eq[String]("plabel_" + b, prb.label)
          h.assert_eq[String]("pref_" + b, prb.reference)
          h.assert_eq[String]("psha_" + b, prb.sha)
          h.assert_eq[String]("login_" + b, prb.user.login)
          h.assert_eq[String]("rfull_" + b, prb.repo.full_name)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestPullRequestBaseJSONConverterMissingField is UnitTest
  fun name(): String => "pull-request-base-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let required: Array[String] val = ["label"; "ref"; "sha"; "user"; "repo"]
    _TestRequiredFields(
      h,
      PullRequestBaseJSONConverter,
      _TestPullRequestBaseJSON("test"),
      required)

class \nodoc\ _TestIssueCommentJSONConverterPreservesValues is UnitTest
  fun name(): String => "issue-comment-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        try
          let comment =
            IssueCommentJSONConverter(
              JSONNav(_TestIssueCommentObjectJSON(b)), creds)?
          h.assert_eq[String]("body_" + b, comment.body)
          h.assert_eq[String]("url_" + b, comment.url)
          h.assert_eq[String]("html_" + b, comment.html_url)
          h.assert_eq[String]("issue_" + b, comment.issue_url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestIssueCommentJSONConverterMissingField is UnitTest
  fun name(): String => "issue-comment-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let required: Array[String] val =
      ["body"; "url"; "html_url"; "issue_url"]
    _TestRequiredFields(
      h,
      IssueCommentJSONConverter,
      _TestIssueCommentObjectJSON("test"),
      required)

class \nodoc\ _TestGistCommentJSONConverterPreservesValues is UnitTest
  fun name(): String => "gist-comment-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestGistCommentJSON(b)
        try
          let comment = GistCommentJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[I64](31, comment.id)
          h.assert_eq[String]("cnid_" + b, comment.node_id)
          h.assert_eq[String]("curl_" + b, comment.url)
          h.assert_eq[String]("cbody_" + b, comment.body)
          match \exhaustive\ comment.user
          | let u: User => h.assert_eq[String]("login_" + b, u.login)
          | None => h.fail("user should be a User")
          end
          h.assert_eq[String]("cassoc_" + b, comment.author_association)
          h.assert_eq[String]("cca_" + b, comment.created_at)
          h.assert_eq[String]("cua_" + b, comment.updated_at)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGistCommentJSONConverterMissingField is UnitTest
  fun name(): String => "gist-comment-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let required: Array[String] val =
      [ "id"; "node_id"; "url"; "body"; "author_association"; "created_at"
        "updated_at" ]
    _TestRequiredFields(
      h, GistCommentJSONConverter, _TestGistCommentJSON(), required)

class \nodoc\ _TestGistCommitJSONConverterPreservesValues is UnitTest
  fun name(): String => "gist-commit-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestGistCommitJSON(b)
        try
          let commit = GistCommitJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[String]("gversion_" + b, commit.version)
          h.assert_eq[String]("gurl_" + b, commit.url)
          h.assert_eq[String]("gcommitted_" + b, commit.committed_at)
          h.assert_eq[I64](4, commit.change_status.additions)
          h.assert_eq[I64](2, commit.change_status.deletions)
          h.assert_eq[I64](6, commit.change_status.total)
          match \exhaustive\ commit.user
          | let u: User => h.assert_eq[String]("login_" + b, u.login)
          | None => h.fail("user should be a User")
          end
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestGistCommitJSONConverterMissingField is UnitTest
  fun name(): String => "gist-commit-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let required: Array[String] val =
      ["version"; "url"; "committed_at"; "change_status"]
    _TestRequiredFields(
      h, GistCommitJSONConverter, _TestGistCommitJSON(), required)

primitive \nodoc\ _TestBranchJSON
  fun apply(b: String val, protected: Bool = false): JSONObject =>
    let commit = JSONObject
      .update("sha", "bsha_" + b)
      .update("url", "burl_" + b)
    JSONObject
      .update("name", "bname_" + b)
      .update("commit", commit)
      .update("protected", protected)

primitive \nodoc\ _TestTagJSON
  fun apply(b: String val): JSONObject =>
    let commit = JSONObject
      .update("sha", "tsha_" + b)
      .update("url", "turl_" + b)
    JSONObject
      .update("name", "tname_" + b)
      .update("commit", commit)
      .update("zipball_url", "tzip_" + b)
      .update("tarball_url", "ttar_" + b)

class \nodoc\ _TestBranchJSONConverterPreservesValues is UnitTest
  fun name(): String => "branch-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all2[String, Bool](
      recover val Generators.ascii_printable(1, 20) end,
      recover val Generators.bool() end)(
      {(base, protected, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestBranchJSON(b, protected)
        try
          let branch = BranchJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[String]("bname_" + b, branch.name)
          h.assert_eq[String]("bsha_" + b, branch.commit_sha)
          h.assert_eq[String]("burl_" + b, branch.commit_url)
          h.assert_eq[Bool](protected, branch.protected)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestBranchJSONConverterMissingField is UnitTest
  fun name(): String => "branch-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestBranchJSON("test", true)
    let required: Array[String] val = ["name"; "commit"; "protected"]
    _TestRequiredFields(h, BranchJSONConverter, base, required)
    let creds = _TestDummyCredentials(h)
    let missing_sha = JSONObject.update("url", "burl_test")
    let missing_url = JSONObject.update("sha", "bsha_test")
    let bad_commits: Array[(String, JSONValue)] val =
      [ ("missing commit.sha", missing_sha)
        ("missing commit.url", missing_url)
        ("null commit", None)
        ("string commit", "not-an-object")
        ("int commit", I64(42))
        ("array commit", JSONArray) ]
    for (desc, bad) in bad_commits.values() do
      try
        BranchJSONConverter(JSONNav(base.update("commit", bad)), creds)?
        h.fail("converter should have raised for " + desc)
      end
    end

class \nodoc\ _TestTagJSONConverterPreservesValues is UnitTest
  fun name(): String => "tag-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestTagJSON(b)
        try
          let tag' = TagJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[String]("tname_" + b, tag'.name)
          h.assert_eq[String]("tsha_" + b, tag'.commit_sha)
          h.assert_eq[String]("turl_" + b, tag'.commit_url)
          h.assert_eq[String]("tzip_" + b, tag'.zipball_url)
          h.assert_eq[String]("ttar_" + b, tag'.tarball_url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestTagJSONConverterMissingField is UnitTest
  fun name(): String => "tag-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestTagJSON("test")
    let required: Array[String] val =
      ["name"; "commit"; "zipball_url"; "tarball_url"]
    _TestRequiredFields(h, TagJSONConverter, base, required)
    let creds = _TestDummyCredentials(h)
    let missing_sha = JSONObject.update("url", "turl_test")
    let missing_url = JSONObject.update("sha", "tsha_test")
    let bad_commits: Array[(String, JSONValue)] val =
      [ ("missing commit.sha", missing_sha)
        ("missing commit.url", missing_url)
        ("null commit", None)
        ("string commit", "not-an-object")
        ("int commit", I64(42))
        ("array commit", JSONArray) ]
    for (desc, bad) in bad_commits.values() do
      try
        TagJSONConverter(JSONNav(base.update("commit", bad)), creds)?
        h.fail("converter should have raised for " + desc)
      end
    end

primitive \nodoc\ _TestMilestoneJSON
  """
  Builds a valid milestone JSON object whose string field values end in `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("id", I64(101))
      .update("node_id", "mnid_" + b)
      .update("number", I64(7))
      .update("title", "mtitle_" + b)
      .update("description", "mdesc_" + b)
      .update("state", "mstate_" + b)
      .update("creator", _TestUserJSON(b))
      .update("open_issues", I64(4))
      .update("closed_issues", I64(9))
      .update("url", "murl_" + b)
      .update("html_url", "mhtml_" + b)
      .update("labels_url", "mlabels_" + b)
      .update("created_at", "mca_" + b)
      .update("updated_at", "mua_" + b)
      .update("closed_at", "mcl_" + b)
      .update("due_on", "mdue_" + b)

class \nodoc\ _TestMilestoneJSONConverterPreservesValues is UnitTest
  fun name(): String => "milestone-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestMilestoneJSON(b)
        try
          let m = MilestoneJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[I64](101, m.id)
          h.assert_eq[String]("mnid_" + b, m.node_id)
          h.assert_eq[I64](7, m.number)
          h.assert_eq[String]("mtitle_" + b, m.title)
          _TestAssertOptionalString(
            h, "mdesc_" + b, m.description, "description")
          h.assert_eq[String]("mstate_" + b, m.state)
          h.assert_eq[String]("login_" + b, m.creator.login)
          h.assert_eq[I64](4, m.open_issues)
          h.assert_eq[I64](9, m.closed_issues)
          h.assert_eq[String]("murl_" + b, m.url)
          h.assert_eq[String]("mhtml_" + b, m.html_url)
          h.assert_eq[String]("mlabels_" + b, m.labels_url)
          h.assert_eq[String]("mca_" + b, m.created_at)
          h.assert_eq[String]("mua_" + b, m.updated_at)
          _TestAssertOptionalString(h, "mcl_" + b, m.closed_at, "closed_at")
          _TestAssertOptionalString(h, "mdue_" + b, m.due_on, "due_on")
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestMilestoneJSONConverterMissingField is UnitTest
  fun name(): String => "milestone-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestMilestoneJSON("test")
    let required: Array[String] val =
      [ "id"; "node_id"; "number"; "title"; "state"; "creator"
        "open_issues"; "closed_issues"; "url"; "html_url"; "labels_url"
        "created_at"; "updated_at" ]
    _TestRequiredFields(h, MilestoneJSONConverter, base, required)

class \nodoc\ _TestMilestoneJSONConverterNullAndAbsentOptionalFields
  is UnitTest
  fun name(): String =>
    "milestone-json-converter/null-and-absent-optional-fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let optional_fields: Array[String] val =
      ["description"; "closed_at"; "due_on"]

    // Clear one optional field at a time so swapping two fields fails the test.
    let modes: Array[(String, {(String): JSONObject} val)] val =
      [ ( "null",
          {(field: String): JSONObject =>
            _TestMilestoneJSON("i").update(field, None)
          } val)
        ( "absent",
          {(field: String): JSONObject =>
            _TestMilestoneJSON("i").remove(field)
          } val) ]
    for (desc, make_obj) in modes.values() do
      let m_desc =
        MilestoneJSONConverter(JSONNav(make_obj("description")), creds)?
      _TestAssertOptionalString(h, None, m_desc.description, desc + " desc")
      _TestAssertOptionalString(
        h, "mcl_i", m_desc.closed_at, desc + " desc keeps closed_at")
      _TestAssertOptionalString(
        h, "mdue_i", m_desc.due_on, desc + " desc keeps due_on")

      let m_closed =
        MilestoneJSONConverter(JSONNav(make_obj("closed_at")), creds)?
      _TestAssertOptionalString(
        h, "mdesc_i", m_closed.description, desc + " closed keeps desc")
      _TestAssertOptionalString(
        h, None, m_closed.closed_at, desc + " closed_at")
      _TestAssertOptionalString(
        h, "mdue_i", m_closed.due_on, desc + " closed keeps due_on")

      let m_due = MilestoneJSONConverter(JSONNav(make_obj("due_on")), creds)?
      _TestAssertOptionalString(
        h, "mdesc_i", m_due.description, desc + " due keeps desc")
      _TestAssertOptionalString(
        h, "mcl_i", m_due.closed_at, desc + " due keeps closed_at")
      _TestAssertOptionalString(h, None, m_due.due_on, desc + " due_on")
    end

    let emptied =
      _TestMilestoneJSON("e")
        .update("description", "")
        .update("closed_at", "")
        .update("due_on", "")
    let me = MilestoneJSONConverter(JSONNav(emptied), creds)?
    _TestAssertOptionalString(h, "", me.description, "empty description")
    _TestAssertOptionalString(h, "", me.closed_at, "empty closed_at")
    _TestAssertOptionalString(h, "", me.due_on, "empty due_on")

    for field in optional_fields.values() do
      let bad_values: Array[(String, JSONValue)] val =
        [ ("int", I64(5))
          ("bool", true)
          ("array", JSONArray)
          ("object", JSONObject) ]
      for (desc, bad) in bad_values.values() do
        try
          let obj = _TestMilestoneJSON("bad").update(field, bad)
          MilestoneJSONConverter(JSONNav(obj), creds)?
          h.fail("expected error for " + field + " = " + desc)
        end
      end
    end

class \nodoc\ _TestMilestoneJSONConverterNullCreator is UnitTest
  fun name(): String => "milestone-json-converter/null-creator"

  fun ref apply(h: TestHelper) =>
    _TestRejectsMalformed(
      h, MilestoneJSONConverter, _TestMilestoneJSON("nc"), [("creator", None)])

primitive \nodoc\ _TestCommitSummaryJSON
  """
  Builds a valid CommitSummary JSON object (without `files`) whose string
  field values end in `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("sha", "cssha_" + b)
      .update("commit", _TestGitCommitJSON(b))
      .update("url", "csurl_" + b)
      .update("html_url", "cshtml_" + b)
      .update("comments_url", "cscurl_" + b)

class \nodoc\ _TestCommitSummaryJSONConverterPreservesValues is UnitTest
  fun name(): String => "commit-summary-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let author =
          JSONObject
            .update("name", "aname_" + b)
            .update("email", "aemail_" + b)
        let committer =
          JSONObject
            .update("name", "cname_" + b)
            .update("email", "cemail_" + b)
        let git_commit =
          JSONObject
            .update("author", author)
            .update("committer", committer)
            .update("message", "message_" + b)
            .update("url", "gcurl_" + b)
        let obj =
          _TestCommitSummaryJSON(b)
            .update("commit", git_commit)
        try
          let cs = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[String]("cssha_" + b, cs.sha)
          h.assert_eq[String]("aname_" + b, cs.git_commit.author.name)
          h.assert_eq[String]("aemail_" + b, cs.git_commit.author.email)
          h.assert_eq[String]("cname_" + b, cs.git_commit.committer.name)
          h.assert_eq[String]("cemail_" + b, cs.git_commit.committer.email)
          h.assert_eq[String]("message_" + b, cs.git_commit.message)
          h.assert_eq[String]("gcurl_" + b, cs.git_commit.url)
          h.assert_eq[String]("csurl_" + b, cs.url)
          h.assert_eq[String]("cshtml_" + b, cs.html_url)
          h.assert_eq[String]("cscurl_" + b, cs.comments_url)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestCommitSummaryJSONConverterMissingField is UnitTest
  fun name(): String => "commit-summary-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestCommitSummaryJSON("test")
    let required: Array[String] val =
      ["sha"; "commit"; "url"; "html_url"; "comments_url"]
    _TestRequiredFields(h, CommitSummaryJSONConverter, base, required)
    let creds = _TestDummyCredentials(h)
    let bad_commits: Array[(String, JSONValue)] val =
      [ ("missing commit.message", _TestGitCommitJSON("test").remove("message"))
        ("null commit.author",
          _TestGitCommitJSON("test").update("author", None))
        ("null commit.committer",
          _TestGitCommitJSON("test").update("committer", None))
        ("null commit", None)
        ("string commit", "not-an-object")
        ("int commit", I64(42))
        ("array commit", JSONArray) ]
    for (desc, bad) in bad_commits.values() do
      try
        CommitSummaryJSONConverter(JSONNav(base.update("commit", bad)), creds)?
        h.fail("converter should have raised for " + desc)
      end
    end

primitive \nodoc\ _TestPullRequestReviewCommentJSON
  """
  Builds a sample pull request review comment JSON object whose string field
  values include `b`.
  """
  fun apply(b: String val): JSONObject =>
    JSONObject
      .update("id", I64(301))
      .update("node_id", "prrc_nid_" + b)
      .update("url", "prrc_url_" + b)
      .update("html_url", "prrc_html_" + b)
      .update("pull_request_url", "prrc_prurl_" + b)
      .update("pull_request_review_id", I64(401))
      .update("in_reply_to_id", I64(299))
      .update("diff_hunk", "@@ -1,3 +1,4 @@_" + b)
      .update("path", "src/" + b + ".pony")
      .update("commit_id", "prrc_cid_" + b)
      .update("original_commit_id", "prrc_ocid_" + b)
      .update("user", _TestUserJSON(b))
      .update("body", "prrc_body_" + b)
      .update("line", I64(42))
      .update("original_line", I64(40))
      .update("start_line", I64(38))
      .update("original_start_line", I64(36))
      .update("side", "RIGHT_" + b)
      .update("start_side", "LEFT_" + b)
      .update("subject_type", "line_" + b)
      .update("author_association", "MEMBER_" + b)
      .update("created_at", "prrc_ca_" + b)
      .update("updated_at", "prrc_ua_" + b)

primitive \nodoc\ _TestAssertOptionalI64
  """
  Fails the test unless `actual` equals `expected`: the same `I64`, or both
  `None`.
  """
  fun apply(
    h: (TestHelper | PropertyHelper),
    expected: (I64 | None),
    actual: (I64 | None),
    what: String)
  =>
    match \exhaustive\ (expected, actual)
    | (let e: I64, let a: I64) => h.assert_eq[I64](e, a, what)
    | (None, None) => None
    | (let e: I64, None) =>
      h.fail(what + ": expected " + e.string() + ", got None")
    | (None, let a: I64) =>
      h.fail(what + ": expected None, got " + a.string())
    end

class \nodoc\ _TestPRReviewCommentJSONConverterPreservesValues is UnitTest
  fun name(): String =>
    "pull-request-review-comment-json-converter/preserves-values"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    h.for_all[String](
      recover val Generators.ascii_printable(1, 20) end)(
      {(base, h)(creds) =>
        let b: String val = base.clone()
        let obj = _TestPullRequestReviewCommentJSON(b)
        try
          let c = PullRequestReviewCommentJSONConverter(JSONNav(obj), creds)?
          h.assert_eq[I64](301, c.id)
          h.assert_eq[String]("prrc_nid_" + b, c.node_id)
          h.assert_eq[String]("prrc_url_" + b, c.url)
          h.assert_eq[String]("prrc_html_" + b, c.html_url)
          h.assert_eq[String]("prrc_prurl_" + b, c.pull_request_url)
          _TestAssertOptionalI64(
            h, I64(401), c.pull_request_review_id, "pull_request_review_id")
          _TestAssertOptionalI64(
            h, I64(299), c.in_reply_to_id, "in_reply_to_id")
          h.assert_eq[String]("@@ -1,3 +1,4 @@_" + b, c.diff_hunk)
          h.assert_eq[String]("src/" + b + ".pony", c.path)
          h.assert_eq[String]("prrc_cid_" + b, c.commit_id)
          h.assert_eq[String]("prrc_ocid_" + b, c.original_commit_id)
          match \exhaustive\ c.user
          | let u: User => h.assert_eq[String]("login_" + b, u.login)
          | None => h.fail("user should be a User")
          end
          h.assert_eq[String]("prrc_body_" + b, c.body)
          _TestAssertOptionalI64(h, I64(42), c.line, "line")
          _TestAssertOptionalI64(h, I64(40), c.original_line, "original_line")
          _TestAssertOptionalI64(h, I64(38), c.start_line, "start_line")
          _TestAssertOptionalI64(
            h, I64(36), c.original_start_line, "original_start_line")
          _TestAssertOptionalString(h, "RIGHT_" + b, c.side, "side")
          _TestAssertOptionalString(h, "LEFT_" + b, c.start_side, "start_side")
          _TestAssertOptionalString(
            h, "line_" + b, c.subject_type, "subject_type")
          h.assert_eq[String]("MEMBER_" + b, c.author_association)
          h.assert_eq[String]("prrc_ca_" + b, c.created_at)
          h.assert_eq[String]("prrc_ua_" + b, c.updated_at)
        else
          h.fail("converter raised an error")
        end
      })?

class \nodoc\ _TestPRReviewCommentJSONConverterMissingField is UnitTest
  fun name(): String =>
    "pull-request-review-comment-json-converter/missing-field"

  fun ref apply(h: TestHelper) =>
    let base = _TestPullRequestReviewCommentJSON("test")
    let required: Array[String] val =
      [ "id"; "node_id"; "url"; "html_url"; "pull_request_url"; "diff_hunk"
        "path"; "commit_id"; "original_commit_id"; "body"
        "author_association"; "created_at"; "updated_at" ]
    _TestRequiredFields(
      h, PullRequestReviewCommentJSONConverter, base, required)

class \nodoc\ _TestPRReviewCommentJSONConverterOptionalFields is UnitTest
  fun name(): String =>
    "pull-request-review-comment-json-converter/optional-fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let modes: Array[(String, {(String): JSONObject} val)] val =
      [ ( "null",
          {(field: String): JSONObject =>
            _TestPullRequestReviewCommentJSON("i").update(field, None)
          } val)
        ( "absent",
          {(field: String): JSONObject =>
            _TestPullRequestReviewCommentJSON("i").remove(field)
          } val) ]
    for (desc, make_obj) in modes.values() do
      let c_rev =
        PullRequestReviewCommentJSONConverter(
          JSONNav(make_obj("pull_request_review_id")), creds)?
      _TestAssertOptionalI64(
        h, None, c_rev.pull_request_review_id, desc + " review_id")
      _TestAssertOptionalI64(
        h, I64(299), c_rev.in_reply_to_id, desc + " review_id keeps reply")

      let c_rep =
        PullRequestReviewCommentJSONConverter(
          JSONNav(make_obj("in_reply_to_id")), creds)?
      _TestAssertOptionalI64(
        h, I64(401), c_rep.pull_request_review_id, desc + " reply keeps rev")
      _TestAssertOptionalI64(
        h, None, c_rep.in_reply_to_id, desc + " in_reply_to_id")

      let c_user =
        PullRequestReviewCommentJSONConverter(JSONNav(make_obj("user")), creds)?
      h.assert_true(c_user.user is None, desc + " user should be None")
      _TestAssertOptionalI64(h, I64(42), c_user.line, desc + " user keeps line")

      let c_line =
        PullRequestReviewCommentJSONConverter(JSONNav(make_obj("line")), creds)?
      _TestAssertOptionalI64(h, None, c_line.line, desc + " line")
      _TestAssertOptionalI64(
        h, I64(40), c_line.original_line, desc + " line keeps original_line")

      let c_oline =
        PullRequestReviewCommentJSONConverter(
          JSONNav(make_obj("original_line")), creds)?
      _TestAssertOptionalI64(
        h, I64(42), c_oline.line, desc + " oline keeps line")
      _TestAssertOptionalI64(
        h, None, c_oline.original_line, desc + " original_line")

      let c_sline =
        PullRequestReviewCommentJSONConverter(
          JSONNav(make_obj("start_line")), creds)?
      _TestAssertOptionalI64(h, None, c_sline.start_line, desc + " start_line")
      _TestAssertOptionalI64(
        h, I64(36), c_sline.original_start_line, desc + " sline keeps osline")

      let c_osline =
        PullRequestReviewCommentJSONConverter(
          JSONNav(make_obj("original_start_line")), creds)?
      _TestAssertOptionalI64(
        h, I64(38), c_osline.start_line, desc + " osline keeps start_line")
      _TestAssertOptionalI64(
        h, None, c_osline.original_start_line, desc + " original_start_line")

      let c_side =
        PullRequestReviewCommentJSONConverter(JSONNav(make_obj("side")), creds)?
      _TestAssertOptionalString(h, None, c_side.side, desc + " side")
      _TestAssertOptionalString(
        h, "LEFT_i", c_side.start_side, desc + " side keeps start_side")

      let c_sside =
        PullRequestReviewCommentJSONConverter(
          JSONNav(make_obj("start_side")), creds)?
      _TestAssertOptionalString(
        h, "RIGHT_i", c_sside.side, desc + " start_side keeps side")
      _TestAssertOptionalString(
        h, None, c_sside.start_side, desc + " start_side")

      let c_subj =
        PullRequestReviewCommentJSONConverter(
          JSONNav(make_obj("subject_type")), creds)?
      _TestAssertOptionalString(
        h, None, c_subj.subject_type, desc + " subject_type")
      _TestAssertOptionalString(
        h, "RIGHT_i", c_subj.side, desc + " subject_type keeps side")
    end

    let zeroed =
      _TestPullRequestReviewCommentJSON("z")
        .update("pull_request_review_id", I64(0))
        .update("in_reply_to_id", I64(0))
        .update("line", I64(0))
        .update("original_line", I64(0))
        .update("start_line", I64(0))
        .update("original_start_line", I64(0))
        .update("side", "")
        .update("start_side", "")
        .update("subject_type", "")
    let cz = PullRequestReviewCommentJSONConverter(JSONNav(zeroed), creds)?
    _TestAssertOptionalI64(h, I64(0), cz.pull_request_review_id, "zero rev")
    _TestAssertOptionalI64(h, I64(0), cz.in_reply_to_id, "zero reply")
    _TestAssertOptionalI64(h, I64(0), cz.line, "zero line")
    _TestAssertOptionalI64(h, I64(0), cz.original_line, "zero oline")
    _TestAssertOptionalI64(h, I64(0), cz.start_line, "zero sline")
    _TestAssertOptionalI64(h, I64(0), cz.original_start_line, "zero osline")
    _TestAssertOptionalString(h, "", cz.side, "empty side")
    _TestAssertOptionalString(h, "", cz.start_side, "empty start_side")
    _TestAssertOptionalString(h, "", cz.subject_type, "empty subject_type")

    let int_fields: Array[String] val =
      [ "pull_request_review_id"; "in_reply_to_id"; "line"; "original_line"
        "start_line"; "original_start_line" ]
    for field in int_fields.values() do
      _TestRejectsMalformed(
        h,
        PullRequestReviewCommentJSONConverter,
        _TestPullRequestReviewCommentJSON("bad"),
        [ (field, "not-an-int")
          (field, true)
          (field, JSONArray)
          (field, JSONObject) ])
    end
    let str_fields: Array[String] val = ["side"; "start_side"; "subject_type"]
    for field in str_fields.values() do
      _TestRejectsMalformed(
        h,
        PullRequestReviewCommentJSONConverter,
        _TestPullRequestReviewCommentJSON("bad"),
        [ (field, I64(5))
          (field, true)
          (field, JSONArray)
          (field, JSONObject) ])
    end
    _TestRejectsMalformed(
      h,
      PullRequestReviewCommentJSONConverter,
      _TestPullRequestReviewCommentJSON("bad"),
      [ ("user", "not-a-user")
        ("user", I64(5))
        ("user", JSONArray)
        ("user", JSONObject) ])
