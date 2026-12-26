use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type ReleaseOrError is (Release | req.RequestError)

class val Release
  """
  A GitHub release, containing its tag, target commit, release
  notes body, draft/prerelease status, and associated assets.
  You can list or upload assets and update or delete the release.

  If you construct a release or convert JSON yourself, use trusted values for
  `url`, `assets_url`, and each item's `url` in `assets`. If your credentials
  include a token, calling `update` or `delete` sends it to `url`.
  Calling `get_assets` sends the token to `assets_url`. Calling `download`,
  `update` or `delete` on an item in `assets` sends it to that asset's `url`.
  Use a trusted `upload_url`. Calling `upload_asset` sends the file name,
  data, optional label and any token to that URL.

  `name`, `body`, `published_at`, `tarball_url`, and `zipball_url` are `None`
  when their value is null. `body` is also `None` when the response omits it.
  A draft release has null `published_at`, `tarball_url`, and `zipball_url`.
  A null asset uploader causes `ConversionFailed` for the release or the
  page that contains it.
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

  fun get_assets(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Asset] | req.RequestError)]
  =>
    """
    Lists the assets attached to this release as a paginated list. Use this
    method when a release has more assets than the inline `assets` array or
    when you want to control page size with `MakePerPage`. Use `next_page()`
    to fetch the next page. A null asset uploader causes `ConversionFailed`
    for the page.
    """
    GetReleaseAssets._list(assets_url, _creds, per_page)

  fun upload_asset(
    asset_name: String,
    data: Array[U8] val,
    label: (String | None) = None)
    : Promise[AssetOrError]
  =>
    """
    Uploads a file to this release and returns its metadata. Pass the file
    name without a path. The optional label is the display text. The
    `assets` array stays unchanged. The upload has a 300-second deadline.

    The upload URL must end in `/releases/{id}/assets{?name,label}` with
    this release's numeric ID in place of `{id}`. Otherwise the operation
    returns `InvalidURL`. See `UploadReleaseAsset` for memory use, the
    deadline and how to check a failed upload.
    """
    UploadReleaseAsset._upload(upload_url, id, asset_name, data, _creds, label)

  fun update(
    new_tag_name: (String | None) = None,
    new_name: (String | None) = None,
    new_body: (String | None) = None,
    new_target_commitish: (String | None) = None,
    new_draft: (Bool | None) = None,
    new_prerelease: (Bool | None) = None)
    : Promise[ReleaseOrError]
  =>
    """
    Updates this release on GitHub. On success, the promise resolves to a new
    `Release`, and the original object stays unchanged. Passing `None` omits a
    field. Pass `new_draft = false` to publish a draft release or
    `new_prerelease = false` to clear prerelease status. Publishing a
    non-prerelease draft marks it as the repository's latest release on GitHub.
    See `UpdateRelease` for details on `ConversionFailed`.
    """
    UpdateRelease.by_url(
      url,
      _creds,
      new_tag_name,
      new_name,
      new_body,
      new_target_commitish,
      new_draft,
      new_prerelease)

  fun delete(): Promise[req.DeletedOrError] =>
    """
    Deletes this release from GitHub. The Git tag stays in the repository.
    """
    DeleteRelease.by_url(url, _creds)

primitive GetLatestRelease
  """
  Fetches the latest published release, excluding prereleases.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[ReleaseOrError]
  =>
    """
    Fetches the latest published release, excluding prereleases.
    """
    _apply_at("https://api.github.com", owner, repo, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[ReleaseOrError]
  =>
    _ReleaseQuery.one(
      _ReleaseQuery.template(base_url) + "/latest",
      _ReleaseQuery.variables(owner, repo),
      creds)

primitive GetReleaseByTag
  """
  Fetches the published release for a tag.
  """
  fun apply(
    owner: String,
    repo: String,
    tag_name: String,
    creds: req.Credentials)
    : Promise[ReleaseOrError]
  =>
    """
    Fetches the published release for a tag.
    """
    _apply_at("https://api.github.com", owner, repo, tag_name, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    tag_name: String,
    creds: req.Credentials)
    : Promise[ReleaseOrError]
  =>
    _ReleaseQuery.one(
      _ReleaseQuery.template(base_url) + "/tags{/tag}",
      _ReleaseQuery.variables(owner, repo) .> set("tag", tag_name),
      creds)

primitive GetRelease
  """
  Fetches a release by its numeric ID.
  """
  fun apply(
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials)
    : Promise[ReleaseOrError]
  =>
    """
    Fetches a release by its numeric ID.
    """
    _apply_at("https://api.github.com", owner, repo, release_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials)
    : Promise[ReleaseOrError]
  =>
    _ReleaseQuery.one(
      _ReleaseQuery.template(base_url),
      _ReleaseQuery.variables(owner, repo) .> set("id", release_id.string()),
      creds)

primitive GetRepositoryReleases
  """
  Lists releases, including drafts visible to the caller.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Release] | req.RequestError)]
  =>
    """
    Lists releases, including drafts visible to the caller.
    Use `MakePerPage` to set the page size and `next_page()` to continue.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Release] | req.RequestError)]
  =>
    _ReleaseQuery.list(
      _ReleaseQuery.template(base_url),
      _ReleaseQuery.variables(owner, repo),
      creds,
      per_page)

primitive _ReleaseQuery
  fun template(base_url: String): String =>
    base_url + "/repos{/owner}{/repo}/releases{/id}"

  fun variables(owner: String, repo: String): ut.URITemplateVariables =>
    ut.URITemplateVariables .> set("owner", owner) .> set("repo", repo)

  fun one(
    template': String,
    vars: ut.URITemplateVariables,
    creds: req.Credentials)
    : Promise[ReleaseOrError]
  =>
    let p = Promise[ReleaseOrError]
    match \exhaustive\ ut.URITemplateParse(template')
    | let tpl: ut.URITemplate =>
      let r = req.ResultReceiver[Release](p, ReleaseJSONConverter)
      req.JSONRequester.get(creds, tpl.expand(vars), r)
    | let e: ut.URITemplateParseError => p(req.InvalidURL(e.message))
    end
    p

  fun list(
    template': String,
    vars: ut.URITemplateVariables,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Release] | req.RequestError)]
  =>
    let p = Promise[(PaginatedList[Release] | req.RequestError)]
    match \exhaustive\ ut.URITemplateParse(template')
    | let tpl: ut.URITemplate =>
      let url: String val = tpl.expand(vars)
      let target =
        match \exhaustive\ per_page
        | let size: PerPage =>
          url + req.QueryParams([("per_page", size().string())])
        | None => url
        end
      let converter = PaginatedListJSONConverter[Release](ReleaseJSONConverter)
      let r = PaginatedResultReceiver[Release](p, converter)
      req.LinkedJSONRequester(creds, target, r)
    | let e: ut.URITemplateParseError => p(req.InvalidURL(e.message))
    end
    p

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
    let r = req.ResultReceiver[Release](p, ReleaseJSONConverter)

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

primitive UpdateRelease
  """
  Updates an existing release on a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials,
    tag_name: (String | None) = None,
    name: (String | None) = None,
    body: (String | None) = None,
    target_commitish: (String | None) = None,
    draft: (Bool | None) = None,
    prerelease: (Bool | None) = None)
    : Promise[ReleaseOrError]
  =>
    """
    Updates the release identified by `release_id`. Passing `None` omits a
    field so GitHub keeps its current value. Pass `draft = false` to publish a
    draft release or `prerelease = false` to clear prerelease status.
    Publishing a non-prerelease draft marks it as the repository's latest
    release on GitHub. Passing an empty string sends `""` instead of omitting
    the field.

    If you get `ConversionFailed`, check GitHub before retrying. GitHub may
    have accepted the write. A null asset uploader also causes
    `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      release_id,
      creds,
      tag_name,
      name,
      body,
      target_commitish,
      draft,
      prerelease)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials,
    tag_name: (String | None) = None,
    name: (String | None) = None,
    body: (String | None) = None,
    target_commitish: (String | None) = None,
    draft: (Bool | None) = None,
    prerelease: (Bool | None) = None)
    : Promise[ReleaseOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(_ReleaseQuery.template(base_url))
    | let tpl: ut.URITemplate =>
      let vars =
        _ReleaseQuery.variables(owner, repo)
          .> set("id", release_id.string())
      by_url(
        tpl.expand(vars),
        creds,
        tag_name,
        name,
        body,
        target_commitish,
        draft,
        prerelease)
    | let e: ut.URITemplateParseError =>
      Promise[ReleaseOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials,
    tag_name: (String | None) = None,
    name: (String | None) = None,
    body: (String | None) = None,
    target_commitish: (String | None) = None,
    draft: (Bool | None) = None,
    prerelease: (Bool | None) = None)
    : Promise[ReleaseOrError]
  =>
    """
    Updates a release at a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL.
    """
    let p = Promise[ReleaseOrError]
    let r = req.ResultReceiver[Release](p, ReleaseJSONConverter)
    var obj = JSONObject
    match tag_name
    | let value: String => obj = obj.update("tag_name", value)
    end
    match name
    | let value: String => obj = obj.update("name", value)
    end
    match body
    | let value: String => obj = obj.update("body", value)
    end
    match target_commitish
    | let value: String => obj = obj.update("target_commitish", value)
    end
    match draft
    | let value: Bool => obj = obj.update("draft", value)
    end
    match prerelease
    | let value: Bool => obj = obj.update("prerelease", value)
    end
    let json = obj.print()
    req.JSONRequester.patch(creds, url, consume json, r)
    p

primitive DeleteRelease
  """
  Deletes a release from a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Deletes the release identified by `release_id`. The Git tag stays in the
    repository.
    """
    _apply_at("https://api.github.com", owner, repo, release_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(_ReleaseQuery.template(base_url))
    | let tpl: ut.URITemplate =>
      let vars =
        _ReleaseQuery.variables(owner, repo)
          .> set("id", release_id.string())
      by_url(tpl.expand(vars), creds)
    | let e: ut.URITemplateParseError =>
      Promise[req.DeletedOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Deletes a release at a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL. The Git tag stays in the repository.
    """
    let p = Promise[req.DeletedOrError]
    req.NoContentRequester.delete(creds, url, req.DeletedResultReceiver(p))
    p

primitive ReleaseJSONConverter
  is req.JSONConverter[Release]
  """
  Converts a JSON object from the releases API into a Release.

  Use trusted JSON when supplying credentials with a token. Calling `update`
  or `delete` on the returned `Release` sends that token to `url`.
  Calling `get_assets` sends the token to `assets_url`. Calling `download`,
  `update` or `delete` on any item in `assets` sends it to that asset's `url`.
  Calling `upload_asset` sends the file name, data, optional label and any
  token to the destination in `upload_url`. Use a trusted upload URL even
  without a token.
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
