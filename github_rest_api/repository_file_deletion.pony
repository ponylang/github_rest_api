use "json"
use "promises"
use req = "request"

type RepositoryFileDeletionOrError is
  (RepositoryFileDeletion | req.RequestError)
  """
  The result of deleting a file or a request error.
  """

class val RepositoryFileDeletion
  """
  `commit_sha` identifies the commit that deleted the file.
  """
  let commit_sha: String

  new val create(commit_sha': String) =>
    """
    Record the commit SHA from GitHub.
    """
    commit_sha = commit_sha'

primitive RepositoryFileDeletionJSONConverter is
  req.JSONConverter[RepositoryFileDeletion]
  """
  Read the commit SHA from a file deletion response.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RepositoryFileDeletion ? =>
    """
    Require a string at `commit.sha`. GitHub returns null for `content`.
    """
    RepositoryFileDeletion(json("commit")("sha").as_string()?)

primitive DeleteRepositoryFile
  """
  Delete a file in one commit. Use `GetRepositoryContent` on the target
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
    creds: req.Credentials,
    branch: (String | None) = None)
    : Promise[RepositoryFileDeletionOrError]
  =>
    """
    Pass an unencoded path relative to the repository root. An empty
    string, `.` or `..` for the owner, repository or any path component
    gives `InvalidURL`. The path must identify a file.

    Pass the old blob SHA as `sha` and the commit message as `message`.
    GitHub uses the authenticated user as author and committer.

    Omit `branch` to use the default branch. GitHub validates the SHA,
    commit message and branch. The request preserves empty strings
    for `sha`, `message` and `branch`.
    Wait for each file write to finish before starting another.

    A 200 response must include the commit SHA as a string. A missing
    or invalid field gives `ConversionFailed`. A 409 conflict gives
    `UnexpectedStatus`. Check the branch before retrying. GitHub can
    commit the deletion even if the call fails.
    The requester follows up to five valid same-origin 307 or 308 redirects.
    It resends the DELETE and its body each time.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      path,
      sha,
      message,
      creds,
      branch)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    path: String,
    sha: String,
    message: String,
    creds: req.Credentials,
    branch: (String | None) = None)
    : Promise[RepositoryFileDeletionOrError]
  =>
    _send(
      _RepositoryURL(base_url, owner, repo),
      path,
      sha,
      message,
      creds,
      branch)

  fun _send(
    repository: (String | req.InvalidURL),
    path: String,
    sha: String,
    message: String,
    creds: req.Credentials,
    branch: (String | None))
    : Promise[RepositoryFileDeletionOrError]
  =>
    let p = Promise[RepositoryFileDeletionOrError]
    match \exhaustive\ _RepositoryFileWriteURL(repository, path)
    | let url: String =>
      let payload = JSONObject.update("sha", sha).update("message", message)
      let body =
        match \exhaustive\ branch
        | None => payload
        | let name: String => payload.update("branch", name)
        end
      let receiver =
        req.ResultReceiver[RepositoryFileDeletion](
          p, RepositoryFileDeletionJSONConverter)
      req.JSONRequester.delete_with_body(creds, url, body.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
