use "json"
use "promises"
use req = "request"

type GitCommitObjectOrError is (GitCommitObject | req.RequestError)
  """
  The result of fetching or creating a Git commit.
  """

class val GitCommitObject
  """
  A Git commit object. Pass `tree_sha` to `GetGitTree` to list the
  root directory. `parent_shas` preserves GitHub's order. A root commit
  has no parents. A merge has more than one.

  `author_date` and `committer_date` keep the timestamps from GitHub.
  For the nested data in a `GetCommit` response, see `GitCommit`.
  """
  let sha: String
  let url: String
  let node_id: String
  let html_url: String
  let author: GitPerson
  let author_date: String
  let committer: GitPerson
  let committer_date: String
  let message: String
  let tree_sha: String
  let parent_shas: Array[String] val

  new val create(
    sha': String,
    url': String,
    node_id': String,
    html_url': String,
    author': GitPerson,
    author_date': String,
    committer': GitPerson,
    committer_date': String,
    message': String,
    tree_sha': String,
    parent_shas': Array[String] val)
  =>
    """
    Pass an empty array for a root commit.
    """
    sha = sha'
    url = url'
    node_id = node_id'
    html_url = html_url'
    author = author'
    author_date = author_date'
    committer = committer'
    committer_date = committer_date'
    message = message'
    tree_sha = tree_sha'
    parent_shas = parent_shas'

primitive GitCommitObjectJSONConverter is req.JSONConverter[GitCommitObject]
  """
  Convert a Git commit object from the Git database API.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GitCommitObject ? =>
    """
    Require the root tree SHA and a SHA for every parent.
    """
    let parents = json("parents").as_array()?
    let shas = recover trn Array[String](parents.size()) end
    for parent in parents.values() do
      shas.push(JSONNav(parent)("sha").as_string()?)
    end
    GitCommitObject(
      json("sha").as_string()?,
      json("url").as_string()?,
      json("node_id").as_string()?,
      json("html_url").as_string()?,
      GitPersonJSONConverter(json("author"), creds)?,
      json("author")("date").as_string()?,
      GitPersonJSONConverter(json("committer"), creds)?,
      json("committer")("date").as_string()?,
      json("message").as_string()?,
      json("tree")("sha").as_string()?,
      consume shas)

primitive GetGitCommit
  """
  Fetch a Git commit by SHA.
  """
  fun apply(
    owner: String,
    repo: String,
    commit_sha: String,
    creds: req.Credentials)
    : Promise[GitCommitObjectOrError]
  =>
    """
    Pass a commit SHA to read its root tree SHA, parents, message,
    author and committer. For file changes, use `GetCommit`.

    Public commits need no token. A fine-grained token needs read access
    to Contents. An empty string, `.` or `..` for `owner`, `repo` or
    `commit_sha` causes `InvalidURL`. GitHub validates the SHA. A 404 or
    409 response gives `UnexpectedStatus`.
    """
    _apply_at("https://api.github.com", owner, repo, commit_sha, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    commit_sha: String,
    creds: req.Credentials)
    : Promise[GitCommitObjectOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), commit_sha, creds)

  fun _get(
    repository: (String | req.InvalidURL),
    commit_sha: String,
    creds: req.Credentials)
    : Promise[GitCommitObjectOrError]
  =>
    let p = Promise[GitCommitObjectOrError]
    let endpoint =
      match \exhaustive\ repository
      | let base: String =>
        _ExpandTemplateSegment(
          base + "/git/commits{/sha}",
          "sha",
          "Commit SHA",
          commit_sha,
          "Missing commit SHA")
      | let err: req.InvalidURL => err
      end
    match \exhaustive\ endpoint
    | let url: String =>
      let receiver =
        req.ResultReceiver[GitCommitObject](p, GitCommitObjectJSONConverter)
      req.JSONRequester.get(creds, url, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
