use "json"
use "pony_test"
use req = "request"

primitive \nodoc\ _TestRejectsMalformed
  """
  Checks that `base` converts, then that replacing each field in `malformed`
  with its paired value makes the converter raise.
  """
  fun apply[A: Any #share](
    h: TestHelper,
    converter: req.JSONConverter[A],
    base: JSONObject,
    malformed: Array[(String, JSONValue)] val)
  =>
    let creds = _TestDummyCredentials(h)
    try
      converter(JSONNav(base), creds)?
    else
      h.fail("base fixture should convert")
      return
    end
    for (field, value) in malformed.values() do
      try
        converter(JSONNav(base.update(field, value)), creds)?
        h.fail("converter should have raised for malformed field " + field)
      end
    end

primitive \nodoc\ _TestGistCommentJSON
  """
  Builds a valid gist comment JSON object whose field values end in `b`.
  """
  fun apply(b: String val = "test"): JSONObject =>
    JSONObject
      .update("id", I64(31))
      .update("node_id", "cnid_" + b)
      .update("url", "curl_" + b)
      .update("body", "cbody_" + b)
      .update("user", _TestUserJSON(b))
      .update("author_association", "cassoc_" + b)
      .update("created_at", "cca_" + b)
      .update("updated_at", "cua_" + b)

primitive \nodoc\ _TestGistCommitJSON
  """
  Builds a valid gist commit JSON object whose field values end in `b`.
  """
  fun apply(b: String val = "test"): JSONObject =>
    JSONObject
      .update("version", "gversion_" + b)
      .update("url", "gurl_" + b)
      .update("committed_at", "gcommitted_" + b)
      .update(
        "change_status",
        JSONObject
          .update("additions", I64(4))
          .update("deletions", I64(2))
          .update("total", I64(6)))
      .update("user", _TestUserJSON(b))

class \nodoc\ _TestGistJSONConverterMalformedOptionalFields is UnitTest
  fun name(): String => "gist-json-converter/malformed-optional-fields"

  fun ref apply(h: TestHelper) =>
    _TestRejectsMalformed(
      h,
      GistJSONConverter,
      _TestGistJSON("test"),
      [ ("owner", JSONObject); ("owner", "octocat"); ("owner", I64(1))
        ("comments_enabled", "false"); ("comments_enabled", I64(0))
        ("comments_enabled", JSONObject) ])

class \nodoc\ _TestGistJSONConverterNullOptionalFields is UnitTest
  fun name(): String => "gist-json-converter/null-optional-fields"

  fun ref apply(h: TestHelper) =>
    let json =
      _TestGistJSON("test")
        .update("owner", None)
        .update("comments_enabled", None)
    try
      let gist = GistJSONConverter(JSONNav(json), _TestDummyCredentials(h))?
      h.assert_true(gist.owner is None, "owner should be None")
      h.assert_true(gist.comments_enabled, "comments_enabled should be true")
    else
      h.fail("converter raised for null optional fields")
    end

class \nodoc\ _TestGistFileJSONConverterMalformedOptionalFields is UnitTest
  fun name(): String => "gist-file-json-converter/malformed-optional-fields"

  fun ref apply(h: TestHelper) =>
    _TestRejectsMalformed(
      h,
      GistFileJSONConverter,
      _TestGistFileJSON("test"),
      [ ("content", I64(1)); ("content", true); ("content", JSONObject)
        ("encoding", I64(1)); ("encoding", true); ("encoding", JSONArray)
        ("truncated", "no"); ("truncated", I64(0)); ("truncated", JSONObject) ])

class \nodoc\ _TestGistFileJSONConverterNullOptionalFields is UnitTest
  fun name(): String => "gist-file-json-converter/null-optional-fields"

  fun ref apply(h: TestHelper) =>
    let json =
      _TestGistFileJSON("test")
        .update("content", None)
        .update("encoding", None)
        .update("truncated", None)
    try
      let file =
        GistFileJSONConverter(JSONNav(json), _TestDummyCredentials(h))?
      h.assert_true(file.content is None, "content should be None")
      h.assert_true(file.encoding is None, "encoding should be None")
      h.assert_true(file.truncated is None, "truncated should be None")
    else
      h.fail("converter raised for null optional fields")
    end

class \nodoc\ _TestRepoJSONConverterMalformedOptionalFields is UnitTest
  fun name(): String => "repo-json-converter/malformed-optional-fields"

  fun ref apply(h: TestHelper) =>
    _TestRejectsMalformed(
      h,
      RepositoryJSONConverter,
      _TestRepositoryJSON("test"),
      [ ("organization", JSONObject); ("organization", "ponylang")
        ("network_count", "1"); ("network_count", true)
        ("network_count", JSONObject)
        ("subscribers_count", "1"); ("subscribers_count", true)
        ("subscribers_count", JSONArray) ])

class \nodoc\ _TestRepoJSONConverterNullOptionalFields is UnitTest
  fun name(): String => "repo-json-converter/null-optional-fields"

  fun ref apply(h: TestHelper) =>
    let json =
      _TestRepositoryJSON("test")
        .update("organization", None)
        .update("license", None)
        .update("network_count", None)
        .update("subscribers_count", None)
    try
      let repo =
        RepositoryJSONConverter(JSONNav(json), _TestDummyCredentials(h))?
      h.assert_true(repo.organization is None, "organization should be None")
      h.assert_true(repo.license is None, "license should be None")
      h.assert_true(repo.network_count is None, "network_count should be None")
      h.assert_true(
        repo.subscribers_count is None, "subscribers_count should be None")
    else
      h.fail("converter raised for null optional fields")
    end

class \nodoc\ _TestGistCommentJSONConverterOptionalUser is UnitTest
  fun name(): String => "gist-comment-json-converter/optional-user"

  fun ref apply(h: TestHelper) =>
    _TestRejectsMalformed(
      h,
      GistCommentJSONConverter,
      _TestGistCommentJSON(),
      [("user", JSONObject); ("user", "octocat"); ("user", I64(1))])
    let creds = _TestDummyCredentials(h)
    let base = _TestGistCommentJSON()
    try
      let present = GistCommentJSONConverter(JSONNav(base), creds)?
      match \exhaustive\ present.user
      | let u: User => h.assert_eq[String]("login_test", u.login)
      | None => h.fail("present user should be a User")
      end
    else
      h.fail("converter raised for a valid user")
    end
    try
      let absent =
        GistCommentJSONConverter(JSONNav(base.remove("user")), creds)?
      h.assert_true(absent.user is None, "absent user should be None")
    else
      h.fail("converter raised for an absent user")
    end
    try
      let null =
        GistCommentJSONConverter(JSONNav(base.update("user", None)), creds)?
      h.assert_true(null.user is None, "null user should be None")
    else
      h.fail("converter raised for a null user")
    end

class \nodoc\ _TestGistCommitJSONConverterOptionalUser is UnitTest
  fun name(): String => "gist-commit-json-converter/optional-user"

  fun ref apply(h: TestHelper) =>
    _TestRejectsMalformed(
      h,
      GistCommitJSONConverter,
      _TestGistCommitJSON(),
      [("user", JSONObject); ("user", "octocat"); ("user", I64(1))])
    let creds = _TestDummyCredentials(h)
    let base = _TestGistCommitJSON()
    try
      let present = GistCommitJSONConverter(JSONNav(base), creds)?
      match \exhaustive\ present.user
      | let u: User => h.assert_eq[String]("login_test", u.login)
      | None => h.fail("present user should be a User")
      end
    else
      h.fail("converter raised for a valid user")
    end
    try
      let absent =
        GistCommitJSONConverter(JSONNav(base.remove("user")), creds)?
      h.assert_true(absent.user is None, "absent user should be None")
    else
      h.fail("converter raised for an absent user")
    end
    try
      let null =
        GistCommitJSONConverter(JSONNav(base.update("user", None)), creds)?
      h.assert_true(null.user is None, "null user should be None")
    else
      h.fail("converter raised for a null user")
    end

class \nodoc\ _TestRepoJSONConverterOtherLicense is UnitTest
  """
  GitHub reports an unidentified license as "Other" with a null `url`.
  `License.url` cannot hold null yet (#233), so the repository must still
  convert, with `license` set to `None`.
  """
  fun name(): String => "repo-json-converter/other-license"

  fun ref apply(h: TestHelper) =>
    let other =
      JSONObject
        .update("key", "other")
        .update("name", "Other")
        .update("spdx_id", "NOASSERTION")
        .update("url", None)
        .update("node_id", "MDc6TGljZW5zZTA=")
    let json = _TestRepositoryJSON("test").update("license", other)
    try
      let repo =
        RepositoryJSONConverter(JSONNav(json), _TestDummyCredentials(h))?
      h.assert_true(repo.license is None, "license should be None")
    else
      h.fail("a repository with the Other license should convert")
    end
