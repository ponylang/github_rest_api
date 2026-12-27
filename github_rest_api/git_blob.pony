use "json"
use "promises"
use req = "request"

type GitBlobOrError is (GitBlob | req.RequestError)
  """
  The result of fetching a Git blob.
  """

class val GitBlob
  """
  The contents of a Git object of type `"blob"`. `size` counts bytes
  before encoding. GitHub returns Base64. `content` includes any line
  breaks in the response. Check `encoding` before decoding `content`.
  """
  let sha: String
  let url: String
  let node_id: String
  let size: I64
  let content: String
  let encoding: String

  new val create(
    sha': String,
    url': String,
    node_id': String,
    size': I64,
    content': String,
    encoding': String)
  =>
    """
    Create a blob with its content in the supplied encoding.
    """
    sha = sha'
    url = url'
    node_id = node_id'
    size = size'
    content = content'
    encoding = encoding'

primitive GitBlobJSONConverter is req.JSONConverter[GitBlob]
  """
  Convert a Git blob without decoding its content.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GitBlob ? =>
    """
    Require all six fields, including an integer byte count.
    """
    GitBlob(
      json("sha").as_string()?,
      json("url").as_string()?,
      json("node_id").as_string()?,
      json("size").as_i64()?,
      json("content").as_string()?,
      json("encoding").as_string()?)

primitive GetGitBlob
  """
  Fetch a Git blob by SHA.
  """
  fun apply(
    owner: String,
    repo: String,
    blob_sha: String,
    creds: req.Credentials)
    : Promise[GitBlobOrError]
  =>
    """
    Pass a blob SHA such as the `sha` of a regular file in a directory
    listing. A blob SHA selects the same content even if the branch moves.

    Public blobs need no token. A fine-grained token needs read access to
    Contents. An empty string, `.` or `..` for `owner`, `repo` or `blob_sha`
    causes `InvalidURL`. GitHub validates the SHA. A 404 or 409 response
    gives `UnexpectedStatus`.

    The 10 MiB response limit includes the JSON and Base64 overhead.
    A larger response body gives `InvalidHTTPResponse`. A null `size`
    gives `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, blob_sha, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    blob_sha: String,
    creds: req.Credentials)
    : Promise[GitBlobOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), blob_sha, creds)

  fun _get(
    repository: (String | req.InvalidURL),
    blob_sha: String,
    creds: req.Credentials)
    : Promise[GitBlobOrError]
  =>
    let p = Promise[GitBlobOrError]
    let endpoint =
      match \exhaustive\ repository
      | let base: String =>
        _ExpandTemplateSegment(
          base + "/git/blobs{/sha}",
          "sha",
          "Blob SHA",
          blob_sha,
          "Missing blob SHA")
      | let err: req.InvalidURL => err
      end
    match \exhaustive\ endpoint
    | let url: String =>
      let receiver = req.ResultReceiver[GitBlob](p, GitBlobJSONConverter)
      req.JSONRequester.get(creds, url, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
