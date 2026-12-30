use "json"
use "promises"
use req = "request"

class val GitCommitIdentity
  """
  Author or committer details for `CreateGitCommit`. This library requires
  both a name and an email address for either role. Repository readers
  may see both values.
  """
  let name: String
  let email: String
  let date: (String | None)

  new val create(
    name': String,
    email': String,
    date': (String | None) = None)
  =>
    """
    Pass an ISO 8601 timestamp such as `2026-01-01T00:00:00Z`.
    With `None`, the request omits the date.
    """
    name = name'
    email = email'
    date = date'

  fun _json(): JSONObject =>
    let identity = JSONObject.update("name", name).update("email", email)
    match \exhaustive\ date
    | let timestamp: String => identity.update("date", timestamp)
    | None => identity
    end

primitive CreateGitCommit
  """
  Create a Git commit object without moving a branch. A fine-grained
  token needs write access to Contents.
  """
  fun apply(
    owner: String,
    repo: String,
    message: String,
    tree_sha: String,
    parent_shas: Array[String] val,
    creds: req.Credentials,
    author: (GitCommitIdentity | None) = None,
    committer: (GitCommitIdentity | None) = None,
    signature: (String | None) = None)
    : Promise[GitCommitObjectOrError]
  =>
    """
    Pass the SHA of a tree from `CreateGitTree` or an existing tree.
    Supply one full parent SHA for an ordinary commit, an empty array
    for a root commit or multiple SHAs in order for a merge. GitHub
    uses the supplied tree as the complete snapshot. It does not merge
    the parent trees for you.

    By default GitHub uses the authenticated user and current date for
    the author and copies the author details for the committer. To supply
    a signature, pass an ASCII-armored detached PGP signature for the
    exact commit. Pass the author and committer names, email addresses
    and dates that you used to sign the commit. `CreateGitCommit` sends
    the signature without verifying it. `GitCommitObject` omits GitHub's
    verification report.

    The request omits absent options and preserves empty strings.
    GitHub validates the commit data. An empty string, `.` or `..` for
    `owner` or `repo` causes `InvalidURL`. A 409 or 422 gives
    `UnexpectedStatus`.

    Repository readers may see the commit even before you update a
    reference. The requester repeats the POST on same-origin 307 and
    308 redirects. GitHub may have stored the commit even if the request
    fails. A retry with a different timestamp can create another commit.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      message,
      tree_sha,
      parent_shas,
      creds,
      author,
      committer,
      signature)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    message: String,
    tree_sha: String,
    parent_shas: Array[String] val,
    creds: req.Credentials,
    author: (GitCommitIdentity | None) = None,
    committer: (GitCommitIdentity | None) = None,
    signature: (String | None) = None)
    : Promise[GitCommitObjectOrError]
  =>
    _send(
      _RepositoryURL(base_url, owner, repo),
      message,
      tree_sha,
      parent_shas,
      creds,
      author,
      committer,
      signature)

  fun _send(
    repository: (String | req.InvalidURL),
    message: String,
    tree_sha: String,
    parent_shas: Array[String] val,
    creds: req.Credentials,
    author: (GitCommitIdentity | None),
    committer: (GitCommitIdentity | None),
    signature: (String | None))
    : Promise[GitCommitObjectOrError]
  =>
    let p = Promise[GitCommitObjectOrError]
    match \exhaustive\ repository
    | let base: String =>
      var body = JSONObject.update("message", message)
        .update("tree", tree_sha)
        .update("parents", _StringArrayJSON(parent_shas))
      match author
      | let writer: GitCommitIdentity =>
        body = body.update("author", writer._json())
      end
      match committer
      | let person: GitCommitIdentity =>
        body = body.update("committer", person._json())
      end
      match signature
      | let value: String => body = body.update("signature", value)
      end
      let receiver =
        req.ResultReceiver[GitCommitObject](p, GitCommitObjectJSONConverter)
      req.JSONRequester.post(
        creds, base + "/git/commits", body.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
