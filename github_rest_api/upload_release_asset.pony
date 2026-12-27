use "promises"
use req = "request"
use ut = "uri/template"

primitive UploadReleaseAsset
  """
  Uploads a file to a GitHub release and returns the asset metadata.

  Allow memory for several file-sized buffers per upload, including TLS
  buffers. The 300-second deadline includes the upload and the response.
  Preparing a large request can delay the timeout notification.
  If the server rejects a large upload and stops reading, you can get
  a connection error instead of the HTTP error. After 60 seconds without
  activity, the connection can close with `ConnectionClosedEarly`. If the
  deadline expires first, you get `RequestTimedOut`.

  Check the release assets before retrying. GitHub can still process a
  request after a timeout. GitHub can store the file even if a null
  uploader causes `ConversionFailed`. GitHub can rename files. An HTTP 502
  response can leave an empty asset in the `starter` state. Check the name,
  state and size. A duplicate name can cause HTTP 422. This operation
  does not replace an existing file.
  """
  fun apply(
    owner: String,
    repo: String,
    release_id: I64,
    asset_name: String,
    data: Array[U8] val,
    creds: req.Credentials,
    label: (String | None) = None)
    : Promise[AssetOrError]
  =>
    """
    Sends `data` to `uploads.github.com` as `application/octet-stream`.
    Pass the file name without a path. Use `label` for the display text.
    `None` omits the label. An empty string sends an empty label.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`
    before a connection opens.
    """
    _apply_at(
      "https://uploads.github.com",
      owner,
      repo,
      release_id,
      asset_name,
      data,
      creds,
      label)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    release_id: I64,
    asset_name: String,
    data: Array[U8] val,
    creds: req.Credentials,
    label: (String | None) = None)
    : Promise[AssetOrError]
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return Promise[AssetOrError] .> apply(e)
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return Promise[AssetOrError] .> apply(e)
    end
    let vars = ut.URITemplateVariables
      .> set("owner", owner)
      .> set("repo", repo)
      .> set("release_id", release_id.string())
    _send(
      base_url + "/repos{/owner}{/repo}/releases{/release_id}/assets" +
        "{?name,label}",
      vars,
      asset_name,
      data,
      creds,
      label)

  fun _upload(
    template: String,
    release_id: I64,
    asset_name: String,
    data: Array[U8] val,
    creds: req.Credentials,
    label: (String | None))
    : Promise[AssetOrError]
  =>
    let suffix: String =
      "/releases/" + release_id.string() + "/assets{?name,label}"
    let offset = template.size().isize() - suffix.size().isize()
    let prefix = template.substring(0, offset)
    if (offset <= 0) or not template.at(suffix, offset) or
      prefix.contains("?") or prefix.contains("#") or prefix.contains("{") or
      prefix.contains("}")
    then
      return _invalid()
    end
    _send(template, ut.URITemplateVariables, asset_name, data, creds, label)

  fun _invalid(): Promise[AssetOrError] =>
    Promise[AssetOrError] .> apply(req.InvalidURL(
      "Expected a release upload URL with the release ID and {?name,label}"))

  fun _send(
    template: String,
    vars: ut.URITemplateVariables,
    asset_name: String,
    data: Array[U8] val,
    creds: req.Credentials,
    label: (String | None))
    : Promise[AssetOrError]
  =>
    vars.set("name", asset_name)
    match label
    | let l: String => vars.set("label", l)
    end
    match \exhaustive\ ut.URITemplateParse(template)
    | let tpl: ut.URITemplate =>
      let p = Promise[AssetOrError]
      let r = req.ResultReceiver[Asset](p, AssetJSONConverter)
      req.JSONRequester.post_binary(creds, tpl.expand(vars), data, r)
      p
    | let e: ut.URITemplateParseError => _invalid()
    end
