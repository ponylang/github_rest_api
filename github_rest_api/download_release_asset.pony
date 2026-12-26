use "files"
use "promises"
use req = "request"
use ut = "uri/template"

primitive DownloadReleaseAsset
  """
  Downloads the bytes of a release asset. For metadata, use `GetReleaseAsset`.

  Give the downloader exclusive access to a fresh, empty, writable
  regular file with the `FileStat` and `FileSeek` capabilities
  at position zero with no queued writes. The downloader closes the file
  on success or failure. Discard partial data on failure. On success,
  check the byte count against the asset size and verify the checksum
  before using the file.

  The download has a 2 GiB limit and a 300-second deadline. File operations
  can delay the timeout notification. After a redirect the downloader omits
  the bearer token. See `BinaryRequester` for redirect and TLS details.
  """
  fun apply(
    owner: String,
    repo: String,
    asset_id: I64,
    destination: File iso,
    creds: req.Credentials)
    : Promise[req.DownloadResult]
  =>
    """
    Return the number of bytes written, a `RequestError` or
    `DownloadWriteFailed`. Private repositories require Contents read access.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      asset_id,
      consume destination,
      creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    asset_id: I64,
    destination: File iso,
    creds: req.Credentials)
    : Promise[req.DownloadResult]
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return _invalid(consume destination, e)
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return _invalid(consume destination, e)
    end
    match \exhaustive\ _ReleaseAssetURL(base_url, owner, repo, asset_id)
    | let url: String => _download(url, consume destination, creds)
    | let _: ut.URITemplateParseError =>
      _invalid(consume destination, req.InvalidURL("Unable to parse URL"))
    end

  fun _invalid(destination: File iso, err: req.InvalidURL)
    : Promise[req.DownloadResult]
  =>
    destination.dispose()
    Promise[req.DownloadResult] .> apply(err)

  fun _download(url: String, destination: File iso, creds: req.Credentials)
    : Promise[req.DownloadResult]
  =>
    let p = Promise[req.DownloadResult]
    req.BinaryRequester.get(creds, url, consume destination, p)
    p
