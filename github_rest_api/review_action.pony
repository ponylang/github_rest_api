use "json"
use "promises"
use req = "request"

type ReviewAction is (ApproveReview | RequestReviewChanges | CommentOnReview)
  """
  The decision and summary to send when submitting a pull request review.
  GitHub validates the text.
  """

class val ApproveReview
  """
  Approve the changes. Omit the body to send no summary.
  """
  let body: (String | None)

  new val create(body': (String | None) = None) =>
    """
    Omit the argument to leave `body` out of the request. An empty string
    sends an explicit empty summary.
    """
    body = body'

class val RequestReviewChanges
  """
  Explain which changes the author needs to make.
  """
  let body: String

  new val create(body': String) =>
    """
    Supply the changes you want the author to make. GitHub validates the
    summary when you submit the review.
    """
    body = body'

class val CommentOnReview
  """
  Submit a summary without approving or requesting changes.
  """
  let body: String

  new val create(body': String) =>
    """
    Supply the review summary. GitHub validates the text when you submit
    the review.
    """
    body = body'

primitive CreatePullRequestReview
  """
  Creates and submits a pull request review in one request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    action: ReviewAction,
    creds: req.Credentials,
    commit_id: (String | None) = None)
    : Promise[PullRequestReviewOrError]
  =>
    """
    GitHub defaults to the latest commit on the pull request. Pass the SHA
    you reviewed to avoid approving a newer head. An empty string, `.`, or
    `..` for `owner` or `repo` causes `InvalidURL` before a connection opens.

    Check GitHub before retrying a failed request. GitHub can accept a review
    even if a null reviewer causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      action,
      creds,
      commit_id)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    action: ReviewAction,
    creds: req.Credentials,
    commit_id: (String | None) = None)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _WriteReview(url, action, creds, commit_id)
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

primitive SubmitPullRequestReview
  """
  Submits an existing pending review and its inline comments.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    action: ReviewAction,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    """
    GitHub checks the review state. An empty string, `.`, or `..` for
    `owner` or `repo` causes `InvalidURL` before a connection opens.

    Check GitHub before retrying a failed request. GitHub can accept a review
    even if a null reviewer causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      review_id,
      action,
      creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    action: ReviewAction,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _submit(url, review_id, action, creds)
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

  fun _submit(
    url: String,
    review_id: I64,
    action: ReviewAction,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    _WriteReview(url + "/" + review_id.string() + "/events", action, creds)

primitive _WriteReview
  fun apply(
    url: String,
    action: ReviewAction,
    creds: req.Credentials,
    commit_id: (String | None) = None)
    : Promise[PullRequestReviewOrError]
  =>
    (let event, let summary) =
      match \exhaustive\ action
      | let a: ApproveReview => ("APPROVE", a.body)
      | let c: RequestReviewChanges => ("REQUEST_CHANGES", c.body)
      | let m: CommentOnReview => ("COMMENT", m.body)
      end
    var obj = JSONObject.update("event", event)
    match summary
    | let body: String =>
      obj = obj.update("body", body)
    end
    match commit_id
    | let sha: String =>
      obj = obj.update("commit_id", sha)
    end
    let p = Promise[PullRequestReviewOrError]
    let r =
      req.ResultReceiver[PullRequestReview](p, PullRequestReviewJSONConverter)
    req.JSONRequester.post_ok(creds, url, obj.print(), r)
    p
