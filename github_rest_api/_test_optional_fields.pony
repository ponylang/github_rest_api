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
      [ ("license", JSONObject); ("license", "MIT"); ("license", I64(1))
        ("organization", JSONObject); ("organization", "ponylang")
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
  GitHub reports an unidentified license as "Other" with a null `url`. The
  repository converts and keeps the license, with `url` set to `None`.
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
      match \exhaustive\ repo.license
      | let l: License =>
        h.assert_eq[String]("Other", l.name)
        h.assert_true(l.url is None, "url should be None")
        match \exhaustive\ l.spdx_id
        | let id: String => h.assert_eq[String]("NOASSERTION", id)
        | None => h.fail("spdx_id should be NOASSERTION")
        end
      | None => h.fail("the Other license should be kept")
      end
    else
      h.fail("a repository with the Other license should convert")
    end

class \nodoc\ _TestNullableFieldsRejectWrongTypes is UnitTest
  """
  The fields that accept null still reject a value of the wrong type.
  """
  fun name(): String => "nullable-fields/reject-wrong-types"

  fun ref apply(h: TestHelper) =>
    _TestRejectsMalformed(
      h,
      UserJSONConverter,
      _TestUserJSON("test"),
      [("gravatar_id", I64(1)); ("gravatar_id", true)])
    _TestRejectsMalformed(
      h,
      LicenseJSONConverter,
      _TestLicenseJSON("test"),
      [ ("url", I64(1)); ("url", true); ("spdx_id", I64(1))
        ("spdx_id", JSONObject) ])
    _TestRejectsMalformed(
      h,
      ReleaseJSONConverter,
      _TestReleaseJSON("test"),
      [ ("name", I64(1)); ("name", true); ("body", I64(1)); ("body", false)
        ("published_at", I64(1)); ("published_at", JSONObject)
        ("tarball_url", I64(1)); ("tarball_url", true); ("zipball_url", I64(1))
        ("zipball_url", JSONArray) ])

class \nodoc\ _TestReleaseJSONConverterAbsentBody is UnitTest
  """
  GitHub's schema does not require a release's `body`, so a release without
  one converts with `body` set to `None`.
  """
  fun name(): String => "release-json-converter/absent-body"

  fun ref apply(h: TestHelper) =>
    let json = _TestReleaseJSON("test").remove("body")
    try
      let release =
        ReleaseJSONConverter(JSONNav(json), _TestDummyCredentials(h))?
      h.assert_true(release.body is None, "body should be None")
    else
      h.fail("a release without a body should convert")
    end

class \nodoc\ _TestReleaseJSONConverterDraft is UnitTest
  """
  A draft release converts. The JSON is a response from GitHub for a new
  draft, with its names, tag, and IDs replaced. A draft has null
  `published_at`, `tarball_url`, and `zipball_url`. This draft was created
  without a body, so its `body` is null too.
  """
  fun name(): String => "release-json-converter/draft"

  fun ref apply(h: TestHelper) =>
    let text =
      """
      {"url": "https://api.github.com/repos/o/r/releases/1",
      "assets_url":
      "https://api.github.com/repos/o/r/releases/1/assets",
      "upload_url":
      "https://uploads.github.com/repos/o/r/releases/1/assets{?name,label}",
      "html_url":
      "https://github.com/o/r/releases/tag/untagged-0123456789abcdef0123",
      "id": 1,
      "author": {"login": "octocat", "id": 2, "node_id": "U_test",
      "avatar_url": "https://avatars.githubusercontent.com/u/2?v=4",
      "gravatar_id": "", "url": "https://api.github.com/users/octocat",
      "html_url": "https://github.com/octocat",
      "followers_url": "https://api.github.com/users/octocat/followers",
      "following_url":
      "https://api.github.com/users/octocat/following{/other_user}",
      "gists_url": "https://api.github.com/users/octocat/gists{/gist_id}",
      "starred_url":
      "https://api.github.com/users/octocat/starred{/owner}{/repo}",
      "subscriptions_url":
      "https://api.github.com/users/octocat/subscriptions",
      "organizations_url": "https://api.github.com/users/octocat/orgs",
      "repos_url": "https://api.github.com/users/octocat/repos",
      "events_url": "https://api.github.com/users/octocat/events{/privacy}",
      "received_events_url":
      "https://api.github.com/users/octocat/received_events",
      "type": "User", "user_view_type": "public", "site_admin": false},
      "node_id": "RE_test", "tag_name": "v1.0.0", "target_commitish": "main",
      "name": "draft check", "draft": true, "immutable": false,
      "prerelease": false, "created_at": "2026-12-10T15:12:24Z",
      "updated_at": "2026-12-10T15:12:24Z", "published_at": null,
      "assets": [], "tarball_url": null, "zipball_url": null, "body": null}
      """
    match \exhaustive\ JSONParser.parse(text)
    | let json: JSONObject =>
      try
        let release =
          ReleaseJSONConverter(JSONNav(json), _TestDummyCredentials(h))?
        h.assert_true(release.draft, "draft should be true")
        h.assert_true(
          release.published_at is None, "published_at should be None")
        h.assert_true(
          release.tarball_url is None, "tarball_url should be None")
        h.assert_true(
          release.zipball_url is None, "zipball_url should be None")
        h.assert_true(release.body is None, "body should be None")
      else
        h.fail("a draft release should convert")
      end
    | let _: JSONParseError => h.fail("the draft release JSON does not parse")
    | let _: JSONValue => h.fail("the draft release JSON is not an object")
    end

class \nodoc\ _TestRepoJSONConverterOwnerNullGravatar is UnitTest
  """
  A repository whose owner has a null `gravatar_id` converts, because the
  nested user accepts null there.
  """
  fun name(): String => "repo-json-converter/owner-null-gravatar"

  fun ref apply(h: TestHelper) =>
    let owner = _TestUserJSON("test").update("gravatar_id", None)
    let json = _TestRepositoryJSON("test").update("owner", owner)
    try
      let repo =
        RepositoryJSONConverter(JSONNav(json), _TestDummyCredentials(h))?
      h.assert_true(
        repo.owner.gravatar_id is None, "gravatar_id should be None")
    else
      h.fail("a repository whose owner has a null gravatar_id should convert")
    end
