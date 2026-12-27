use "json"
use "promises"
use req = "request"

type GitTagOrError is (GitTag | req.RequestError)
  """
  The result of fetching or creating an annotated tag object.
  """

class val GitTagVerification
  """
  GitHub's report on the tag signature. `reason` gives GitHub's reason
  code, such as `"unsigned"`. A missing or null timestamp gives `None`.
  """
  let verified: Bool
  let reason: String
  let verified_at: (String | None)

  new val create(
    verified': Bool,
    reason': String,
    verified_at': (String | None))
  =>
    """
    Pass `None` for `verified_at'` if GitHub omits the timestamp or
    returns null.
    """
    verified = verified'
    reason = reason'
    verified_at = verified_at'

class val GitTag
  """
  An annotated Git tag. `name` holds the `tag` field. `sha` identifies
  the tag object. `object_sha` identifies its immediate target. Check
  `object_type` before you use that SHA. The target can be another tag.

  `tagger_date` holds the date string from the tagger. If GitHub omits
  the verification report or sends null, `verification` is `None`.
  A report with `verified` set to false means GitHub did not verify
  the signature.
  """
  let name: String
  let sha: String
  let url: String
  let node_id: String
  let message: String
  let tagger: GitPerson
  let tagger_date: String
  let object_type: String
  let object_sha: String
  let object_url: String
  let verification: (GitTagVerification | None)

  new val create(
    name': String,
    sha': String,
    url': String,
    node_id': String,
    message': String,
    tagger': GitPerson,
    tagger_date': String,
    object_type': String,
    object_sha': String,
    object_url': String,
    verification': (GitTagVerification | None) = None)
  =>
    """
    Create an annotated tag with its immediate target and optional report.
    """
    name = name'
    sha = sha'
    url = url'
    node_id = node_id'
    message = message'
    tagger = tagger'
    tagger_date = tagger_date'
    object_type = object_type'
    object_sha = object_sha'
    object_url = object_url'
    verification = verification'

primitive GitTagJSONConverter is req.JSONConverter[GitTag]
  """
  Convert an annotated tag, including its tagger and target.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GitTag ? =>
    """
    Require all tag fields in `GitTag` except the verification report.
    A report must include `verified` and `reason`.
    """
    let target = json("object")
    let person = json("tagger")
    let report = json("verification")
    let verification =
      if not _JSONAbsentOrNull(report) then
        let at' = report("verified_at")
        let timestamp = if not _JSONAbsentOrNull(at') then at'.as_string()? end
        GitTagVerification(
          report("verified").as_bool()?,
          report("reason").as_string()?,
          timestamp)
      end
    GitTag(
      json("tag").as_string()?,
      json("sha").as_string()?,
      json("url").as_string()?,
      json("node_id").as_string()?,
      json("message").as_string()?,
      GitPersonJSONConverter(person, creds)?,
      person("date").as_string()?,
      target("type").as_string()?,
      target("sha").as_string()?,
      target("url").as_string()?,
      verification)

primitive GetGitTag
  """
  Fetch one annotated Git tag by its object SHA.
  """
  fun apply(
    owner: String,
    repo: String,
    tag_sha: String,
    creds: req.Credentials)
    : Promise[GitTagOrError]
  =>
    """
    Use `GetGitReference` with a name such as `tags/0.16.0`. If its
    `object_type` is `"tag"`, pass its `object_sha` here. The `commit_sha`
    from `Tag` identifies a commit. A lightweight tag has no tag object.

    Public tags need no token. A fine-grained token needs read access to
    Contents. An empty string, `.` or `..` for `owner`, `repo` or `tag_sha`
    causes `InvalidURL`. GitHub validates the SHA. A 404 or 409 response
    gives `UnexpectedStatus`.
    """
    _apply_at("https://api.github.com", owner, repo, tag_sha, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    tag_sha: String,
    creds: req.Credentials)
    : Promise[GitTagOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), tag_sha, creds)

  fun _get(
    repository: (String | req.InvalidURL),
    tag_sha: String,
    creds: req.Credentials)
    : Promise[GitTagOrError]
  =>
    let p = Promise[GitTagOrError]
    let endpoint =
      match \exhaustive\ repository
      | let base: String =>
        _ExpandTemplateSegment(
          base + "/git/tags{/sha}",
          "sha",
          "Tag SHA",
          tag_sha,
          "Missing tag SHA")
      | let err: req.InvalidURL => err
      end
    match \exhaustive\ endpoint
    | let url: String =>
      let receiver = req.ResultReceiver[GitTag](p, GitTagJSONConverter)
      req.JSONRequester.get(creds, url, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
