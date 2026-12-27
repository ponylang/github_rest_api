use "json"
use "promises"
use req = "request"

type PullRequestBranchUpdateOrError is
  (PullRequestBranchUpdate | req.RequestError)
  """
  GitHub's acknowledgement of a branch update or a request error.
  """

class val PullRequestBranchUpdate
  """
  GitHub accepted the request to update the pull request branch.
  The update can still be in progress. Check the branch for the result.

  `message` and `url` hold the text and URL that GitHub returned.
  A missing or null field gives `None`. Treat the URL as untrusted data.
  """
  let message: (String | None)
  let url: (String | None)

  new val create(message': (String | None), url': (String | None)) =>
    """
    Create an acknowledgement with an optional message and URL.
    """
    message = message'
    url = url'

primitive PullRequestBranchUpdateJSONConverter is
  req.JSONConverter[PullRequestBranchUpdate]
  """
  Convert GitHub's acknowledgement of a branch update.
  """
  fun apply(json: JSONNav, creds: req.Credentials): PullRequestBranchUpdate ? =>
    """
    Require an object. Each non-null field that this model uses must
    contain a string.
    """
    json.as_object()?
    PullRequestBranchUpdate(_string(json("message"))?, _string(json("url"))?)

  fun _string(nav: JSONNav): (String | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_string()? end

primitive UpdatePullRequestBranch
  """
  Ask GitHub to merge the latest base branch changes into the pull request
  branch. This operation does not merge the pull request into its base.

  A fine-grained token needs write access to Pull requests. A GitHub App
  also needs write access to Contents in the head repository.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    expected_head_sha: (String | None) = None)
    : Promise[PullRequestBranchUpdateOrError]
  =>
    """
    Pass the head SHA you reviewed. GitHub returns 422 if the head no
    longer matches. With `None`, GitHub uses the current head.
    If you pass `""`, the request includes an empty `expected_head_sha`.
    The base branch can change in either case.

    A 202 response means GitHub accepted the request. Check the branch
    before you retry a failed request. On a same-origin 307 or 308
    redirect, the requester resends the PUT and its body.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com", owner, repo, number, creds, expected_head_sha)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    expected_head_sha: (String | None) = None)
    : Promise[PullRequestBranchUpdateOrError]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      _send(url + "/pulls/" + number.string(), creds, expected_head_sha)
    | let e: req.InvalidURL =>
      Promise[PullRequestBranchUpdateOrError] .> apply(e)
    end

  fun _send(
    url: String,
    creds: req.Credentials,
    expected_head_sha: (String | None))
    : Promise[PullRequestBranchUpdateOrError]
  =>
    let p = Promise[PullRequestBranchUpdateOrError]
    if url.contains("?") or url.contains("#") then
      let msg = "Expected a pull request URL without a query or fragment"
      return p .> apply(req.InvalidURL(msg))
    end
    let body =
      match \exhaustive\ expected_head_sha
      | None => JSONObject
      | let sha: String => JSONObject.update("expected_head_sha", sha)
      end
    let receiver =
      req.ResultReceiver[PullRequestBranchUpdate](
        p, PullRequestBranchUpdateJSONConverter)
    req.JSONRequester.put_accepted(
      creds, url + "/update-branch", body.print(), receiver)
    p
