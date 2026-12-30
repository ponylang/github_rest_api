use "encode/base64"
use "json"
use "promises"
use req = "request"

type GitBlobSummaryOrError is (GitBlobSummary | req.RequestError)
  """
  The result of creating a Git blob.
  """

class val GitBlobSummary
  """
  The SHA and API URL of a Git blob. Pass `sha` to `GetGitBlob` to
  fetch the content. The 10 MiB limit on the read response includes
  the JSON and Base64 overhead.
  """
  let sha: String
  let url: String

  new val create(sha': String, url': String) =>
    """
    Record the blob SHA and URL from GitHub.
    """
    sha = sha'
    url = url'

primitive GitBlobSummaryJSONConverter is req.JSONConverter[GitBlobSummary]
  """
  Convert GitHub's response to blob creation.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GitBlobSummary ? =>
    """
    Require strings for the blob SHA and URL.
    """
    GitBlobSummary(json("sha").as_string()?, json("url").as_string()?)

primitive CreateGitBlob
  """
  Store file contents as a Git blob without creating a commit or moving
  a branch. A fine-grained token needs write access to Contents.
  """
  fun apply(
    owner: String,
    repo: String,
    data: Array[U8] val,
    creds: req.Credentials)
    : Promise[GitBlobSummaryOrError]
  =>
    """
    Pass raw bytes, including an empty array for an empty blob. The
    request encodes the bytes as Base64. Allow memory for the encoded
    data and JSON. Repository readers may see the contents even if you
    never commit the blob.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    A 201 response must include the SHA and URL. A missing or null value
    gives `ConversionFailed`. A 409 or 422 gives `UnexpectedStatus`.

    The requester repeats the POST on same-origin 307 and 308 redirects.
    GitHub may have stored the blob even if the request fails.
    """
    _apply_at("https://api.github.com", owner, repo, data, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    data: Array[U8] val,
    creds: req.Credentials)
    : Promise[GitBlobSummaryOrError]
  =>
    _send(_RepositoryURL(base_url, owner, repo), data, creds)

  fun _send(
    repository: (String | req.InvalidURL),
    data: Array[U8] val,
    creds: req.Credentials)
    : Promise[GitBlobSummaryOrError]
  =>
    let p = Promise[GitBlobSummaryOrError]
    match \exhaustive\ repository
    | let base: String =>
      let body = JSONObject.update("content", Base64.encode(data))
        .update("encoding", "base64")
      let receiver =
        req.ResultReceiver[GitBlobSummary](p, GitBlobSummaryJSONConverter)
      req.JSONRequester.post(creds, base + "/git/blobs", body.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
