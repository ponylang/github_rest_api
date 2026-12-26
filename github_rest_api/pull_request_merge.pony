use "json"
use "promises"
use req = "request"
use ut = "uri/template"

primitive _PullRequestMergeURL
  fun apply(base_url: String, owner: String, repo: String, number: I64)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL =>
      return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL =>
      return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/pulls{/number}/merge")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      tpl.expand(vars)
    | let e: ut.URITemplateParseError =>
      req.InvalidURL(e.message)
    end

type MergeMethod is (MergeCommit | SquashMerge | RebaseMerge)
  """
  Selects how GitHub integrates changes into the base branch.
  """

primitive MergeCommit
  """
  Preserve the pull request commits and add a merge commit.
  """
  fun json_value(): String =>
    """
    Returns GitHub's name for this method.
    """
    "merge"

primitive SquashMerge
  """
  Combine the changes into one commit on the base branch.
  """
  fun json_value(): String =>
    """
    Returns GitHub's name for this method.
    """
    "squash"

primitive RebaseMerge
  """
  Replay the pull request commits on the base branch.
  """
  fun json_value(): String =>
    """
    Returns GitHub's name for this method.
    """
    "rebase"

type PullRequestMergeResultOrError is
  (PullRequestMergeResult | req.RequestError)
  """
  The promise resolves to this result when you request a merge.
  """

class val PullRequestMergeResult
  """
  GitHub's response to a merge request. Check `merged` for the outcome.
  On success, `sha` identifies the resulting commit on the base branch.
  """
  let sha: String
  let merged: Bool
  let message: String

  new val create(sha': String, merged': Bool, message': String) =>
    """
    Records the SHA, outcome and message that GitHub returned.
    """
    sha = sha'
    merged = merged'
    message = message'

primitive PullRequestMergeResultJSONConverter is
  req.JSONConverter[PullRequestMergeResult]
  """
  Converts the JSON response from the pull request merge endpoint.
  """
  fun apply(json: JSONNav, creds: req.Credentials): PullRequestMergeResult ? =>
    """
    Requires a string SHA, a boolean outcome and a string message.
    """
    PullRequestMergeResult(
      json("sha").as_string()?,
      json("merged").as_bool()?,
      json("message").as_string()?)

primitive MergePullRequest
  """
  Merges a pull request into its base branch. This synchronous endpoint
  cannot merge stacked pull requests or use a merge queue.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    sha: (String | None) = None,
    merge_method: (MergeMethod | None) = None,
    commit_title: (String | None) = None,
    commit_message: (String | None) = None)
    : Promise[PullRequestMergeResultOrError]
  =>
    """
    Pass the head SHA you reviewed. GitHub returns HTTP 409 if the head no
    longer matches. The base branch can still change. Without `sha`, GitHub
    can merge the latest head.

    GitHub checks which merge methods the repository allows. Omit
    `merge_method` to use GitHub's default. Use `commit_title` for the title
    and `commit_message` for extra detail in the automatic commit message.

    An empty string, `.`, or `..` for `owner` or `repo` causes `InvalidURL`
    before a connection opens. GitHub can return HTTP 405 when it cannot
    merge. Check GitHub before retrying a failed request. A merge can succeed
    even if the client cannot read the response.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      creds,
      sha,
      merge_method,
      commit_title,
      commit_message)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    sha: (String | None) = None,
    merge_method: (MergeMethod | None) = None,
    commit_title: (String | None) = None,
    commit_message: (String | None) = None)
    : Promise[PullRequestMergeResultOrError]
  =>
    match \exhaustive\ _PullRequestMergeURL(base_url, owner, repo, number)
    | let url: String =>
      _by_url(url, creds, sha, merge_method, commit_title, commit_message)
    | let e: req.InvalidURL =>
      Promise[PullRequestMergeResultOrError] .> apply(e)
    end

  fun _by_url(
    url: String,
    creds: req.Credentials,
    sha: (String | None),
    merge_method: (MergeMethod | None),
    commit_title: (String | None),
    commit_message: (String | None))
    : Promise[PullRequestMergeResultOrError]
  =>
    var obj = JSONObject
    match sha
    | let s: String => obj = obj.update("sha", s)
    end
    match merge_method
    | let m: MergeMethod => obj = obj.update("merge_method", m.json_value())
    end
    match commit_title
    | let t: String => obj = obj.update("commit_title", t)
    end
    match commit_message
    | let msg: String => obj = obj.update("commit_message", msg)
    end
    let p = Promise[PullRequestMergeResultOrError]
    let r =
      req.ResultReceiver[PullRequestMergeResult](
        p, PullRequestMergeResultJSONConverter)
    req.JSONRequester.put(creds, url, obj.print(), r)
    p
