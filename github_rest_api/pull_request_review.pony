use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type PullRequestReviewOrError is (PullRequestReview | req.RequestError)
  """
  The promise resolves to this result when you fetch, create, update, submit,
  dismiss or delete a pull request review.
  """

class val PullRequestReview
  """
  One review of a pull request. Review states include `COMMENTED`,
  `CHANGES_REQUESTED` and `DISMISSED`.
  `body` holds the review summary. Use `get_comments` to read the inline
  comments that belong to this review.

  A pending review can lack a submission time. If GitHub no longer has the
  reviewed commit, `commit_id` can be `None`. A null reviewer causes
  `ConversionFailed`.

  `PullRequestReview` stores the credentials you supply. Code that receives
  the review can use those credentials to dismiss it.
  Use read-only credentials when you share a review for inspection.
  """
  let _creds: req.Credentials
  let id: I64
  let node_id: String
  let user: User
  let body: String
  let state: String
  let commit_id: (String | None)
  let html_url: String
  let pull_request_url: String
  let author_association: String
  let submitted_at: (String | None)

  new val create(
    creds: req.Credentials,
    id': I64,
    node_id': String,
    user': User,
    body': String,
    state': String,
    commit_id': (String | None),
    html_url': String,
    pull_request_url': String,
    author_association': String,
    submitted_at': (String | None))
  =>
    """
    Supply a trusted `pull_request_url'`. If `creds` includes a token,
    `get_comments`, `submit`, `update`, `dismiss` and `delete` send it to
    endpoints under that URL. `update` sends the new summary and `dismiss`
    sends the dismissal message.
    """
    _creds = creds
    id = id'
    node_id = node_id'
    user = user'
    body = body'
    state = state'
    commit_id = commit_id'
    html_url = html_url'
    pull_request_url = pull_request_url'
    author_association = author_association'
    submitted_at = submitted_at'

  fun update(new_body: String): Promise[PullRequestReviewOrError] =>
    """
    Replace the summary and return the updated review. This object stays
    unchanged. Use a trusted `pull_request_url`. This method sends the new
    summary and any token to that host. A query or fragment gives `InvalidURL`.
    Check GitHub before retrying a failed write.
    """
    UpdatePullRequestReview._update(
      pull_request_url + "/reviews", id, new_body, _creds)

  fun dismiss(message: String): Promise[PullRequestReviewOrError] =>
    """
    Dismiss this review and return the review from GitHub. This object
    stays unchanged. The host in `pull_request_url` receives the message
    and any token. A query or fragment gives `InvalidURL`.
    See `DismissPullRequestReview` for permissions and retry guidance.
    """
    DismissPullRequestReview._dismiss(
      pull_request_url + "/reviews", id, message, _creds)

  fun delete(): Promise[PullRequestReviewOrError] =>
    """
    Delete this review if it is still pending. GitHub checks the current
    state and returns the deleted review. This object stays unchanged.
    Use a trusted `pull_request_url`. This method sends any token to that
    host. A query or fragment gives `InvalidURL`. Check GitHub before
    retrying a failed deletion.
    """
    DeletePendingPullRequestReview._delete(
      pull_request_url + "/reviews", id, _creds)

  fun submit(action: ReviewAction): Promise[PullRequestReviewOrError] =>
    """
    Submits this pending review. GitHub checks the review state. Use the
    returned review for the new state. Check GitHub before retrying a failed
    request. GitHub can accept the review even if the response fails to convert.
    """
    SubmitPullRequestReview._submit(
      pull_request_url + "/reviews", id, action, _creds)

  fun get_comments(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    """
    Lists inline comments for this review alone. Use `MakePerPage` to set
    the page size and `next_page()` on the result to fetch later pages.
    GitHub can omit location fields here. Use `GetPullRequestReviewComment`
    to request more detail for a single comment.
    """
    GetPullRequestReviewCommentsForReview._list(
      pull_request_url + "/reviews", id, _creds, per_page)

primitive PullRequestReviewJSONConverter is req.JSONConverter[PullRequestReview]
  """
  Converts a GitHub pull request review. Use trusted JSON when supplying a
  token. `get_comments`, `submit`, `update`, `dismiss` and `delete` send it to
  URLs derived from `pull_request_url`. `update` sends the new summary and
  `dismiss` sends the dismissal message.
  """
  fun apply(json: JSONNav, creds: req.Credentials): PullRequestReview ? =>
    """
    Requires a reviewer and the `commit_id` key. A null `commit_id` and a
    missing or null `submitted_at` convert to `None`.
    """
    let submitted = json("submitted_at")
    PullRequestReview(
      creds,
      json("id").as_i64()?,
      json("node_id").as_string()?,
      UserJSONConverter(json("user"), creds)?,
      json("body").as_string()?,
      json("state").as_string()?,
      JSONNavUtil.string_or_none(json("commit_id"))?,
      json("html_url").as_string()?,
      json("pull_request_url").as_string()?,
      json("author_association").as_string()?,
      if _JSONAbsentOrNull(submitted) then None else submitted.as_string()? end)

primitive _PullRequestReviewsURL
  fun apply(base_url: String, owner: String, repo: String, number: I64)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/pulls{/number}/reviews")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun item(reviews_url: String, review_id: I64): (String | req.InvalidURL) =>
    if reviews_url.contains("?") or reviews_url.contains("#") then
      req.InvalidURL("Expected a review URL without a query or fragment")
    else
      reviews_url + "/" + review_id.string()
    end

primitive GetPullRequestReviews
  """
  Lists reviews of a pull request in chronological order.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
  =>
    """
    Use `MakePerPage` to set the page size and `next_page()` to continue.
    A null reviewer causes `ConversionFailed` for the page.
    An empty string, `.`, or `..` for `owner` or `repo` causes `InvalidURL`
    before a connection opens.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _list(url, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[PullRequestReview] | req.RequestError)] .> apply(e)
    end

  fun _list(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
  =>
    _GetPaginatedList[PullRequestReview](
      url, PullRequestReviewJSONConverter, creds, per_page)

primitive GetPullRequestReview
  """
  Fetches a single review by pull request number and review ID.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    """
    Returns the review summary and state. A null reviewer causes
    `ConversionFailed`. Call `get_comments` on the review for inline comments.
    An empty string, `.`, or `..` for `owner` or `repo` causes `InvalidURL`
    before a connection opens.
    """
    _apply_at("https://api.github.com", owner, repo, number, review_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _get(url, review_id, creds)
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

  fun _get(reviews_url: String, review_id: I64, creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    let p = Promise[PullRequestReviewOrError]
    let r =
      req.ResultReceiver[PullRequestReview](p, PullRequestReviewJSONConverter)
    req.JSONRequester.get(creds, reviews_url + "/" + review_id.string(), r)
    p

primitive UpdatePullRequestReview
  """
  Replace a pull request review summary. This operation leaves inline
  comments unchanged. To edit one of those comments, use
  `UpdatePullRequestReviewComment`. A fine-grained token needs write
  access to pull requests.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    """
    Use the pull request number and `PullRequestReview.id`. GitHub
    validates the summary. A 422 response gives `UnexpectedStatus`.
    An empty string, `.` or `..` for `owner` or `repo` gives `InvalidURL`.

    Check GitHub before retrying a failed request. GitHub can accept
    the change even if the response fails to convert.
    """
    _apply_at(
      "https://api.github.com", owner, repo, number, review_id, body, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _update(url, review_id, body, creds)
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

  fun _update(
    reviews_url: String,
    review_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL.item(reviews_url, review_id)
    | let url: String =>
      let p = Promise[PullRequestReviewOrError]
      let r =
        req.ResultReceiver[PullRequestReview](p, PullRequestReviewJSONConverter)
      req.JSONRequester.put(
        creds, url, JSONObject.update("body", body).print(), r)
      p
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

primitive DismissPullRequestReview
  """
  Dismiss a submitted review. Give the reason in `message`. Dismissing a
  review can change whether the pull request can merge.

  A fine-grained token needs write access to pull requests. On a protected
  branch, you must administer the repository or have permission to dismiss
  reviews as a user or a team member.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    message: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    """
    Use the pull request number and `PullRequestReview.id`. GitHub checks
    the review state and the message. On success, GitHub returns the
    dismissed review. A 404 or 422 response gives `UnexpectedStatus`.
    An empty string, `.` or `..` for `owner` or `repo` gives `InvalidURL`.

    Check GitHub before retrying a failed request. GitHub can accept
    the change even if the response fails to convert.
    """
    _apply_at(
      "https://api.github.com", owner, repo, number, review_id, message, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    message: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _dismiss(url, review_id, message, creds)
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

  fun _dismiss(
    reviews_url: String,
    review_id: I64,
    message: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL.item(reviews_url, review_id)
    | let url: String =>
      let p = Promise[PullRequestReviewOrError]
      let r =
        req.ResultReceiver[PullRequestReview](p, PullRequestReviewJSONConverter)
      let payload = JSONObject.update("message", message)
        .update("event", "DISMISS")
      req.JSONRequester.put(creds, url + "/dismissals", payload.print(), r)
      p
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

primitive DeletePendingPullRequestReview
  """
  Discard a pending pull request review. GitHub does not allow deletion
  of submitted reviews. A fine-grained token needs write access to pull
  requests.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    """
    Use the pull request number and `PullRequestReview.id`. On success,
    GitHub returns the deleted review. A 404 or 422 response gives
    `UnexpectedStatus`. An empty string, `.` or `..` for `owner` or `repo`
    gives `InvalidURL`.

    Check GitHub before retrying. The deletion can succeed even if the
    response fails to convert.
    """
    _apply_at("https://api.github.com", owner, repo, number, review_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _delete(url, review_id, creds)
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

  fun _delete(reviews_url: String, review_id: I64, creds: req.Credentials)
    : Promise[PullRequestReviewOrError]
  =>
    match \exhaustive\ _PullRequestReviewsURL.item(reviews_url, review_id)
    | let url: String =>
      let p = Promise[PullRequestReviewOrError]
      let r =
        req.ResultReceiver[PullRequestReview](p, PullRequestReviewJSONConverter)
      req.JSONRequester.delete(creds, url, r)
      p
    | let e: req.InvalidURL => Promise[PullRequestReviewOrError] .> apply(e)
    end

primitive GetPullRequestReviewCommentsForReview
  """
  Lists the inline comments from one review. Use `GetPullRequestReviewComments`
  to list inline comments across the entire pull request.

  GitHub can omit `side`, `line`, and `subject_type` from this list.
  `GetPullRequestReviewComment` can return more detail for one comment.
  Its line number can still be null.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    """
    Use `MakePerPage` to set the page size and `next_page()` to continue.
    An empty string, `.`, or `..` for `owner` or `repo` causes `InvalidURL`
    before a connection opens.
    """
    _apply_at(
      "https://api.github.com", owner, repo, number, review_id, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    review_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    match \exhaustive\ _PullRequestReviewsURL(base_url, owner, repo, number)
    | let url: String => _list(url, review_id, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
        .> apply(e)
    end

  fun _list(
    reviews_url: String,
    review_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    _GetPaginatedList[PullRequestReviewComment](
      reviews_url + "/" + review_id.string() + "/comments",
      PullRequestReviewCommentJSONConverter,
      creds,
      per_page)
