use "json"
use "promises"
use req = "request"

type GitTagTarget is (TagCommit | TagTree | TagBlob)
  """
  The object types GitHub accepts when you create a tag object.
  """

primitive TagCommit
  """
  Tag a commit. Pass the commit SHA to `CreateGitTag`.
  """
  fun json_value(): String =>
    """
    Return GitHub's name for this target type.
    """
    "commit"

primitive TagTree
  """
  Tag a tree. Pass the tree SHA to `CreateGitTag`.
  """
  fun json_value(): String =>
    """
    Return GitHub's name for this target type.
    """
    "tree"

primitive TagBlob
  """
  Tag a blob. Pass the blob SHA to `CreateGitTag`.
  """
  fun json_value(): String =>
    """
    Return GitHub's name for this target type.
    """
    "blob"

class val GitTagger
  """
  The identity and optional date to record in a new tag object.
  The tag object can expose this email address to repository readers.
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

primitive CreateGitTag
  """
  Create an annotated Git tag object. This operation creates no reference
  or release. A fine-grained token needs write access to Contents.
  """
  fun apply(
    owner: String,
    repo: String,
    tag_name: String,
    message: String,
    object_sha: String,
    creds: req.Credentials,
    object_type: GitTagTarget = TagCommit,
    tagger: (GitTagger | None) = None)
    : Promise[GitTagOrError]
  =>
    """
    Pass a tag name such as `v1` and the SHA of a commit, tree or blob.
    The target type defaults to `TagCommit`. Use `TagTree` for a tree or
    `TagBlob` for a blob. The request omits the tagger by default.
    The request includes supplied strings even when they are empty.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.

    To publish the tag, call `CreateGitReference` separately with
    `tags/v1` and the returned `GitTag.sha`. For a lightweight tag, call
    `CreateGitReference` directly with the commit SHA.

    The requester repeats the POST on same-origin 307 and 308 redirects.
    GitHub may have created an object even if the request fails, including
    on `ConversionFailed`. A retry can create a different tag object.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      tag_name,
      message,
      object_sha,
      creds,
      object_type,
      tagger)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    tag_name: String,
    message: String,
    object_sha: String,
    creds: req.Credentials,
    object_type: GitTagTarget = TagCommit,
    tagger: (GitTagger | None) = None)
    : Promise[GitTagOrError]
  =>
    _send(
      _RepositoryURL(base_url, owner, repo),
      tag_name,
      message,
      object_sha,
      creds,
      object_type,
      tagger)

  fun _send(
    repository: (String | req.InvalidURL),
    tag_name: String,
    message: String,
    object_sha: String,
    creds: req.Credentials,
    object_type: GitTagTarget,
    tagger: (GitTagger | None))
    : Promise[GitTagOrError]
  =>
    let p = Promise[GitTagOrError]
    match \exhaustive\ repository
    | let base: String =>
      let data = JSONObject.update("tag", tag_name)
        .update("message", message)
        .update("object", object_sha)
        .update("type", object_type.json_value())
      let body =
        match \exhaustive\ tagger
        | let person: GitTagger => data.update("tagger", person._json())
        | None => data
        end
      let receiver = req.ResultReceiver[GitTag](p, GitTagJSONConverter)
      req.JSONRequester.post(creds, base + "/git/tags", body.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
