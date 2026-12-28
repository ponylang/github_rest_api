use "encode/base64"
use "json"
use "promises"
use req = "request"

type RepositoryFileUpdateOrError is (RepositoryFileUpdate | req.RequestError)
  """
  The result of creating or updating a repository file or a request error.
  """

class val RepositoryFileUpdate
  """
  A new or updated file in a commit. `path` identifies the file relative
  to the repository root. `blob_sha` identifies the new file contents.
  `commit_sha` identifies the commit that made the change.
  """
  let path: String
  let blob_sha: String
  let commit_sha: String

  new val create(path': String, blob_sha': String, commit_sha': String) =>
    """
    Record the path and the two SHAs from GitHub.
    """
    path = path'
    blob_sha = blob_sha'
    commit_sha = commit_sha'

primitive RepositoryFileUpdateJSONConverter is
  req.JSONConverter[RepositoryFileUpdate]
  """
  Convert GitHub's response to file creation or replacement.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RepositoryFileUpdate ? =>
    """
    Require strings for the path, blob SHA and commit SHA.
    """
    let content = json("content")
    RepositoryFileUpdate(
      content("path").as_string()?,
      content("sha").as_string()?,
      json("commit")("sha").as_string()?)

primitive CreateRepositoryFile
  """
  Create a file in one commit. This request omits the blob SHA.
  To replace an existing file, use `UpdateRepositoryFile`.

  A fine-grained token needs write access to Contents. To change files in
  `.github/workflows`, also grant write access to Workflows. A classic
  token needs `repo` and, for workflow files, `workflow`.
  """
  fun apply(
    owner: String,
    repo: String,
    path: String,
    message: String,
    data: Array[U8] val,
    creds: req.Credentials,
    branch: (String | None) = None)
    : Promise[RepositoryFileUpdateOrError]
  =>
    """
    Pass an unencoded path relative to the repository root. An empty
    string, `.` or `..` for the owner, repository or any path component
    gives `InvalidURL`. Use a new path on the target branch.

    Supply the complete new file as raw bytes. This operation encodes
    the bytes as Base64. Allow memory for the encoded data and JSON.
    GitHub uses the authenticated user as author and committer.

    Omit `branch` to use the default branch. GitHub validates the
    commit message and branch. The request preserves empty strings
    for `message` and `branch`.
    Wait for each file write to finish before starting another.

    A 201 response must include the file path, blob SHA and commit SHA.
    Missing or null values give `ConversionFailed`. A 409 conflict or a
    200 response gives `UnexpectedStatus`. Check the branch before retrying
    a failed request. GitHub can commit the change even if the call fails.
    The requester follows up to five valid same-origin 307 or 308 redirects.
    It resends the PUT and its body each time.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      path,
      message,
      data,
      creds,
      branch)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    path: String,
    message: String,
    data: Array[U8] val,
    creds: req.Credentials,
    branch: (String | None) = None)
    : Promise[RepositoryFileUpdateOrError]
  =>
    _RepositoryFileWrite(
      _RepositoryURL(base_url, owner, repo),
      path,
      None,
      message,
      data,
      creds,
      branch)

primitive UpdateRepositoryFile
  """
  Replace a file in one commit. Use `GetRepositoryContent` on the target
  branch to get the current `RepositoryFile.sha`. GitHub can return the target
  file's contents with a symbolic link's SHA. To identify a link, check
  `GitTreeEntry.mode` on that branch. A symbolic link has mode `"120000"`.

  A fine-grained token needs write access to Contents. To change files in
  `.github/workflows`, also grant write access to Workflows. A classic
  token needs `repo` and, for workflow files, `workflow`.
  """
  fun apply(
    owner: String,
    repo: String,
    path: String,
    sha: String,
    message: String,
    data: Array[U8] val,
    creds: req.Credentials,
    branch: (String | None) = None)
    : Promise[RepositoryFileUpdateOrError]
  =>
    """
    Pass an unencoded path relative to the repository root. An empty
    string, `.` or `..` for the owner, repository or any path component
    gives `InvalidURL`. The path must identify a file.

    Pass the old blob SHA as `sha` and the commit message as `message`.
    Supply the complete new file as raw bytes. This operation encodes
    the bytes as Base64. Allow memory for the encoded data and JSON.
    GitHub uses the authenticated user as author and committer.

    Omit `branch` to use the default branch. GitHub validates the SHA,
    commit message and branch. The request preserves empty strings
    for `sha`, `message` and `branch`.
    Wait for each file write to finish before starting another.

    A 200 response must include the file path, blob SHA and commit SHA.
    Missing or null values give `ConversionFailed`. A 409 conflict or a
    201 creation gives `UnexpectedStatus`. Check the branch before retrying
    a failed request. GitHub can commit the change even if the call fails.
    The requester follows up to five valid same-origin 307 or 308 redirects.
    It resends the PUT and its body each time.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      path,
      sha,
      message,
      data,
      creds,
      branch)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    path: String,
    sha: String,
    message: String,
    data: Array[U8] val,
    creds: req.Credentials,
    branch: (String | None) = None)
    : Promise[RepositoryFileUpdateOrError]
  =>
    _RepositoryFileWrite(
      _RepositoryURL(base_url, owner, repo),
      path,
      sha,
      message,
      data,
      creds,
      branch)

primitive _RepositoryFileWrite
  fun apply(
    repository: (String | req.InvalidURL),
    path: String,
    sha: (String | None),
    message: String,
    data: Array[U8] val,
    creds: req.Credentials,
    branch: (String | None))
    : Promise[RepositoryFileUpdateOrError]
  =>
    let p = Promise[RepositoryFileUpdateOrError]
    match \exhaustive\ _RepositoryFileWriteURL(repository, path)
    | let url: String =>
      let initial =
        match \exhaustive\ sha
        | None => JSONObject
        | let old: String => JSONObject.update("sha", old)
        end
      let payload = initial
        .update("message", message)
        .update("content", Base64.encode(data))
      let body =
        match \exhaustive\ branch
        | None => payload
        | let name: String => payload.update("branch", name)
        end
      let receiver =
        req.ResultReceiver[RepositoryFileUpdate](
          p, RepositoryFileUpdateJSONConverter)
      if sha is None then
        req.JSONRequester.put_created(creds, url, body.print(), receiver)
      else
        req.JSONRequester.put(creds, url, body.print(), receiver)
      end
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _RepositoryFileWriteURL
  fun apply(repository: (String | req.InvalidURL), path: String)
    : (String | req.InvalidURL)
  =>
    if path == "" then
      req.InvalidURL("File path cannot be empty")
    else
      _RepositoryContentURL(repository, path, None)
    end
