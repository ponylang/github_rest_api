use "files"
use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type AssetOrError is (Asset | req.RequestError)
  """
  Fetching, uploading or updating a release asset returns an `Asset` on
  success or a `RequestError` on failure.
  """

class val Asset
  """
  A file attached to a GitHub release, containing its metadata, size,
  download count, and browser download URL. You can download, update or
  delete an asset through its methods.

  If you construct an asset or convert JSON yourself, use a trusted `url`. If
  your credentials include a token, calling `download`, `update` or `delete`
  sends it to `url`.

  A null `uploader` in an API response causes `ConversionFailed`.
  """
  let _creds: req.Credentials
  let id: I64
  let node_id: String
  let name: String
  let label: (String | None)
  let uploader: User
  let content_type: String
  let state: String
  let size: I64
  let download_count: I64
  let created_at: String
  let updated_at: String
  let url: String
  let browser_download_url: String

  new val create(creds: req.Credentials,
    id': I64,
    node_id': String,
    name': String,
    label': (String | None),
    uploader': User,
    content_type': String,
    state': String,
    size': I64,
    download_count': I64,
    created_at': String,
    updated_at': String,
    url': String,
    browser_download_url': String)
  =>
    _creds = creds
    id = id'
    node_id = node_id'
    name = name'
    label = label'
    uploader = uploader'
    content_type = content_type'
    state = state'
    size = size'
    download_count = download_count'
    created_at = created_at'
    updated_at = updated_at'
    url = url'
    browser_download_url = browser_download_url'

  fun download(destination: File iso): Promise[req.DownloadResult] =>
    """
    Download this asset to a fresh, empty file. The downloader closes it
    on success or failure. Discard partial output on failure. On success,
    compare the returned byte count with `size` and verify the checksum.
    The initial request sends your token, if any, to `url`.
    See `DownloadReleaseAsset` for limits and file requirements.
    """
    DownloadReleaseAsset._download(url, consume destination, _creds)

  fun update(
    new_name: (String | None) = None,
    new_label: (String | None) = None)
    : Promise[AssetOrError]
  =>
    """
    Updates this asset's name or label on GitHub. On success, the promise
    resolves to a new `Asset`, and the original object stays unchanged.
    Passing `None` omits a field; omitting both fields sends `{}`. Passing an
    empty string sends `""` instead of omitting the field. See
    `UpdateReleaseAsset` for details on `ConversionFailed`.
    """
    UpdateReleaseAsset.by_url(url, _creds, new_name, new_label)

  fun delete(): Promise[req.DeletedOrError] =>
    """
    Deletes this asset from its release on GitHub.
    """
    DeleteReleaseAsset.by_url(url, _creds)

primitive GetReleaseAssets
  """
  Lists the assets attached to a release as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Asset] | req.RequestError)]
  =>
    """
    Lists the assets attached to the release identified by `release_id`. Use
    `MakePerPage` to set the page size and `next_page()` to fetch the next
    page. A null asset uploader causes `ConversionFailed` for the page.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      release_id,
      creds,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    release_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Asset] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/releases{/release_id}/assets")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("release_id", release_id.string())
      _list(tpl.expand(vars), creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Asset] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun _list(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Asset] | req.RequestError)]
  =>
    let target =
      match \exhaustive\ per_page
      | let size: PerPage =>
        url + req.QueryParams([("per_page", size().string())])
      | None => url
      end
    let converter = PaginatedListJSONConverter[Asset](AssetJSONConverter)
    let p = Promise[(PaginatedList[Asset] | req.RequestError)]
    let r = PaginatedResultReceiver[Asset](p, converter)
    req.LinkedJSONRequester(creds, target, r)
    p

primitive GetReleaseAsset
  """
  Fetches metadata for a single release asset by its numeric ID.
  """
  fun apply(
    owner: String,
    repo: String,
    asset_id: I64,
    creds: req.Credentials)
    : Promise[AssetOrError]
  =>
    """
    Fetches metadata for the release asset identified by `asset_id`. Returns
    an `Asset`. Use `Asset.download` or `DownloadReleaseAsset` to get the
    file bytes. A null asset uploader causes `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, asset_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    asset_id: I64,
    creds: req.Credentials)
    : Promise[AssetOrError]
  =>
    match \exhaustive\ _ReleaseAssetURL(base_url, owner, repo, asset_id)
    | let u: String => by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[AssetOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials): Promise[AssetOrError] =>
    """
    Fetches release asset metadata from a trusted API URL. If your
    credentials include a token, `by_url` sends it to that URL.
    """
    let p = Promise[AssetOrError]
    let r = req.ResultReceiver[Asset](p, AssetJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

primitive UpdateReleaseAsset
  """
  Updates the file name or label of an existing release asset.
  """
  fun apply(
    owner: String,
    repo: String,
    asset_id: I64,
    creds: req.Credentials,
    name: (String | None) = None,
    label: (String | None) = None)
    : Promise[AssetOrError]
  =>
    """
    Updates the release asset identified by `asset_id`. Passing `None` omits
    a field so GitHub keeps its current value; omitting both fields sends
    `{}`. Passing an empty string sends `""` instead of omitting the field.

    If you get `ConversionFailed`, check GitHub before retrying. GitHub may
    have accepted the write. A null asset uploader also causes
    `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      asset_id,
      creds,
      name,
      label)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    asset_id: I64,
    creds: req.Credentials,
    name: (String | None) = None,
    label: (String | None) = None)
    : Promise[AssetOrError]
  =>
    match \exhaustive\ _ReleaseAssetURL(base_url, owner, repo, asset_id)
    | let u: String => by_url(u, creds, name, label)
    | let e: ut.URITemplateParseError =>
      Promise[AssetOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials,
    name: (String | None) = None,
    label: (String | None) = None)
    : Promise[AssetOrError]
  =>
    """
    Updates a release asset at a trusted API URL. If your credentials include
    a token, `by_url` sends it to that URL.
    """
    let p = Promise[AssetOrError]
    let r = req.ResultReceiver[Asset](p, AssetJSONConverter)
    var obj = JSONObject
    match name
    | let value: String => obj = obj.update("name", value)
    end
    match label
    | let value: String => obj = obj.update("label", value)
    end
    let json = obj.print()
    req.JSONRequester.patch(creds, url, consume json, r)
    p

primitive DeleteReleaseAsset
  """
  Deletes a release asset from a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    asset_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Deletes the release asset identified by `asset_id`.
    """
    _apply_at("https://api.github.com", owner, repo, asset_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    asset_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    match \exhaustive\ _ReleaseAssetURL(base_url, owner, repo, asset_id)
    | let u: String => by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[req.DeletedOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Deletes a release asset at a trusted API URL. If your credentials include
    a token, `by_url` sends it to that URL.
    """
    let p = Promise[req.DeletedOrError]
    req.NoContentRequester.delete(creds, url, req.DeletedResultReceiver(p))
    p

primitive _ReleaseAssetURL
  fun apply(
    base_url: String,
    owner: String,
    repo: String,
    asset_id: I64)
    : (String | ut.URITemplateParseError)
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/releases/assets{/asset_id}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("asset_id", asset_id.string())
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => e
    end

primitive AssetJSONConverter is req.JSONConverter[Asset]
  """
  Converts a JSON object into an Asset.

  Use trusted JSON when supplying credentials with a token. Calling `download`,
  `update` or `delete` on the asset sends the token to the parsed `url`.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Asset ? =>
    """
    Parses the JSON representation of a release asset.
    """
    let id = json("id").as_i64()?
    let node_id = json("node_id").as_string()?
    let name = json("name").as_string()?
    let label = JSONNavUtil.string_or_none(json("label"))?
    let uploader = UserJSONConverter(json("uploader"), creds)?
    let content_type = json("content_type").as_string()?
    let state = json("state").as_string()?
    let size = json("size").as_i64()?
    let download_count = json("download_count").as_i64()?
    let created_at = json("created_at").as_string()?
    let updated_at = json("updated_at").as_string()?
    let url = json("url").as_string()?
    let browser_download_url = json("browser_download_url").as_string()?

    Asset(
      creds,
      id,
      node_id,
      name,
      label,
      uploader,
      content_type,
      state,
      size,
      download_count,
      created_at,
      updated_at,
      url,
      browser_download_url)
