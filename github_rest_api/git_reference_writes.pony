use "json"
use "promises"
use req = "request"

primitive _GitReferenceWriteURL
  fun apply(repository: (String | req.InvalidURL), git_ref: String)
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ repository
    | let url: String =>
      _ExpandTemplateSegment(
        url + "/git/refs{/ref}",
        "ref",
        "Git reference",
        git_ref,
        "Missing Git reference")
    | let e: req.InvalidURL => e
    end

primitive CreateGitReference
  """
  Create a Git reference that points to `sha`.
  """
  fun apply(
    owner: String,
    repo: String,
    git_ref: String,
    sha: String,
    creds: req.Credentials)
    : Promise[GitReferenceOrError]
  =>
    """
    Pass `heads/topic` or `tags/v1`. Omit the leading `refs/` from
    `GitReference.reference`. A leading `refs/` can select another name.
    GitHub cannot create a reference in an empty repository.
    For `heads/topic`, the request body contains `refs/heads/topic`.

    A fine-grained token needs write access to Contents. Some changes
    also require write access to Workflows.
    An empty string, `.` or `..` for `owner`, `repo` or `git_ref` causes
    `InvalidURL`. GitHub validates the reference name. If the result is
    uncertain, check the reference before you retry.
    """
    _apply_at("https://api.github.com", owner, repo, git_ref, sha, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    git_ref: String,
    sha: String,
    creds: req.Credentials)
    : Promise[GitReferenceOrError]
  =>
    _send(_RepositoryURL(base_url, owner, repo), git_ref, sha, creds)

  fun _send(
    repository: (String | req.InvalidURL),
    git_ref: String,
    sha: String,
    creds: req.Credentials)
    : Promise[GitReferenceOrError]
  =>
    let p = Promise[GitReferenceOrError]
    match \exhaustive\ repository
    | let url: String =>
      match _ValidPathSegment.check("Git reference", git_ref)
      | let e: req.InvalidURL => return p .> apply(e)
      end
      let body = JSONObject.update("ref", "refs/" + git_ref).update("sha", sha)
      let r = req.ResultReceiver[GitReference](p, GitReferenceJSONConverter)
      req.JSONRequester.post(creds, url + "/git/refs", body.print(), r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive UpdateGitReference
  """
  Move a Git reference to `sha`.
  """
  fun apply(
    owner: String,
    repo: String,
    git_ref: String,
    sha: String,
    creds: req.Credentials,
    force: Bool = false)
    : Promise[GitReferenceOrError]
  =>
    """
    Pass `heads/topic` or `tags/v1`. Omit the leading `refs/` from
    `GitReference.reference`. A leading `refs/` can select another name.
    By default, GitHub requires a fast-forward update. Setting `force` to
    `true` can discard work, including changes since you read the reference.

    A fine-grained token needs write access to Contents. Some changes
    also require write access to Workflows.
    An empty string, `.` or `..` for `owner`, `repo` or `git_ref` causes
    `InvalidURL`. GitHub validates the reference name. If the result is
    uncertain, check the reference before you retry.
    """
    _apply_at("https://api.github.com", owner, repo, git_ref, sha, creds, force)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    git_ref: String,
    sha: String,
    creds: req.Credentials,
    force: Bool = false)
    : Promise[GitReferenceOrError]
  =>
    _send(_RepositoryURL(base_url, owner, repo), git_ref, sha, creds, force)

  fun _send(
    repository: (String | req.InvalidURL),
    git_ref: String,
    sha: String,
    creds: req.Credentials,
    force: Bool)
    : Promise[GitReferenceOrError]
  =>
    let p = Promise[GitReferenceOrError]
    match \exhaustive\ _GitReferenceWriteURL(repository, git_ref)
    | let url: String =>
      let body = JSONObject.update("sha", sha).update("force", force)
      let r = req.ResultReceiver[GitReference](p, GitReferenceJSONConverter)
      req.JSONRequester.patch(creds, url, body.print(), r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive DeleteGitReference
  """
  Delete a Git reference.
  """
  fun apply(
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass `heads/topic` or `tags/v1`. Omit the leading `refs/` from
    `GitReference.reference`. A leading `refs/` can select another name.
    GitHub does not check the current SHA before deletion. You can delete
    a reference that someone else just moved. GitHub rejects attempts to
    delete the default branch.

    A fine-grained token needs write access to Contents.
    An empty string, `.` or `..` for `owner`, `repo` or `git_ref` causes
    `InvalidURL`. GitHub validates the reference name. If the result is
    uncertain, check the reference before you retry.
    """
    _apply_at("https://api.github.com", owner, repo, git_ref, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    _send(_RepositoryURL(base_url, owner, repo), git_ref, creds)

  fun _send(
    repository: (String | req.InvalidURL),
    git_ref: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    match \exhaustive\ _GitReferenceWriteURL(repository, git_ref)
    | let url: String =>
      req.NoContentRequester.delete(creds, url, req.DeletedResultReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p
