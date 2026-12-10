use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type ReleaseOrError is (Release | req.RequestError)

class val Release
  """
  A GitHub release, containing its tag, target commit, release
  notes body, draft/prerelease status, and associated assets.

  `name`, `body`, `published_at`, `tarball_url`, and `zipball_url` are `None`
  when their value is null. `body` is also `None` when the response omits it.
  A draft release has null `published_at`, `tarball_url`, and `zipball_url`.
  """
  let _creds: req.Credentials
  let id: I64
  let node_id: String
  let author: User
  let tag_name: String
  let target_commitish: String
  let name: (String | None)
  let body: (String | None)
  let draft: Bool
  let prerelease: Bool
  let created_at: String
  let published_at: (String | None)
  let assets: Array[Asset] val
  let url: String
  let assets_url: String
  let upload_url: String
  let html_url: String
  let tarball_url: (String | None)
  let zipball_url: (String | None)

  new val create(
    creds: req.Credentials,
    id': I64,
    node_id': String,
    author': User,
    tag_name': String,
    target_commitish': String,
    name': (String | None),
    body': (String | None),
    draft': Bool,
    prerelease': Bool,
    created_at': String,
    published_at': (String | None),
    assets': Array[Asset] val,
    url': String,
    assets_url': String,
    upload_url': String,
    html_url': String,
    tarball_url': (String | None),
    zipball_url': (String | None))
  =>
    _creds = creds
    id = id'
    node_id = node_id'
    author = author'
    tag_name = tag_name'
    target_commitish = target_commitish'
    name = name'
    body = body'
    draft = draft'
    prerelease = prerelease'
    created_at = created_at'
    published_at = published_at'
    assets = assets'
    url = url'
    assets_url = assets_url'
    upload_url = upload_url'
    html_url = html_url'
    tarball_url = tarball_url'
    zipball_url = zipball_url'

primitive CreateRelease
  """
  Creates a new release on a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    tag_name: String,
    name: String,
    body: String,
    creds: req.Credentials,
    target_commitish: (String | None) = None,
    draft: Bool = false,
    prerelease: Bool = false)
    : Promise[ReleaseOrError]
  =>
    """
    Creates a release by owner and repo name.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      tag_name,
      name,
      body,
      creds,
      target_commitish,
      draft,
      prerelease)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    tag_name: String,
    name: String,
    body: String,
    creds: req.Credentials,
    target_commitish: (String | None) = None,
    draft: Bool = false,
    prerelease: Bool = false)
    : Promise[ReleaseOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
        "{/owner}{/repo}/releases")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      let u: String val = tpl.expand(vars)
      by_url(
        u,
        tag_name,
        name,
        body,
        creds,
        target_commitish,
        draft,
        prerelease)
    | let e: ut.URITemplateParseError =>
      Promise[ReleaseOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    tag_name: String,
    name: String,
    body: String,
    creds: req.Credentials,
    target_commitish: (String | None) = None,
    draft: Bool = false,
    prerelease: Bool = false)
    : Promise[ReleaseOrError]
  =>
    """
    Creates a release by direct API URL.
    """
    let p = Promise[ReleaseOrError]
    let r =
      req.ResultReceiver[Release](
        creds,
        p,
        ReleaseJSONConverter)

    var obj = JSONObject
      .update("tag_name", tag_name)
      .update("name", name)
      .update("body", body)
    match target_commitish
    | let tc: String =>
      obj = obj.update("target_commitish", tc)
    end
    obj = obj
      .update("draft", draft)
      .update("prerelease", prerelease)
    let json = obj.print()
    req.JSONRequester.post(
      creds, url, consume json, r)
    p

primitive ReleaseJSONConverter
  is req.JSONConverter[Release]
  """
  Converts a JSON object from the releases API into a Release.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials)
    : Release ?
  =>
    """
    Converts a JSON object into a Release.
    """
    let id = json("id").as_i64()?
    let node_id = json("node_id").as_string()?
    let author =
      UserJSONConverter(json("author"), creds)?
    let tag_name = json("tag_name").as_string()?
    let target_commitish =
      json("target_commitish").as_string()?
    let name = JSONNavUtil.string_or_none(json("name"))?
    let body_json = json("body")
    let body =
      if _JSONAbsentOrNull(body_json) then
        None
      else
        body_json.as_string()?
      end
    let draft = json("draft").as_bool()?
    let prerelease = json("prerelease").as_bool()?
    let created_at = json("created_at").as_string()?
    let published_at =
      JSONNavUtil.string_or_none(json("published_at"))?

    let assets = recover trn Array[Asset] end
    for i in json("assets").as_array()?.values() do
      let a =
        AssetJSONConverter(JSONNav(i), creds)?
      assets.push(a)
    end

    let url = json("url").as_string()?
    let assets_url =
      json("assets_url").as_string()?
    let upload_url =
      json("upload_url").as_string()?
    let html_url = json("html_url").as_string()?
    let tarball_url =
      JSONNavUtil.string_or_none(json("tarball_url"))?
    let zipball_url =
      JSONNavUtil.string_or_none(json("zipball_url"))?

    Release(
      creds,
      id,
      node_id,
      author,
      tag_name,
      target_commitish,
      name,
      body,
      draft,
      prerelease,
      created_at,
      published_at,
      consume assets,
      url,
      assets_url,
      upload_url,
      html_url,
      tarball_url,
      zipball_url)
