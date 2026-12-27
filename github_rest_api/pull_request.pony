use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type PullRequestOrError is (PullRequest | req.RequestError)

class val PullRequest
  """
  A GitHub pull request. You can update it, merge it or check its merge
  status. Use `update_branch` to bring the base changes into the pull
  request branch. You can list commits, changed files and reviews. You can read
  or post comments and manage review requests.

  `merged_at` holds the merge timestamp from this response. It is `None`
  if GitHub returned null or omitted the timestamp. Call `is_merged()` to
  check the current merge status.

  Use `number` with `GetIssueLabels`, `AddIssueLabels`, `SetIssueLabels`,
  `RemoveIssueLabel` or `RemoveAllIssueLabels`. You can also fetch the pull
  request through `GetIssue`. Each item in `labels` is a repository label:
  calling `update` or `delete` on it edits or permanently deletes the label
  across the entire repository, not just on this pull request.

  If you construct a pull request or convert JSON yourself, use trusted values
  for `url`, `comments_url`, `base.repo`'s API URLs, and each item's `url` in
  `labels`. If your credentials include a token, `update` sends it to `url`,
  `merge` and `is_merged` send it to `url + "/merge"`, and `get_commits`
  sends it to `url + "/commits"`. Both `get_reviews` and `create_review`
  send it to `url + "/reviews"`. The `get_review` method sends the token to
  `url + "/reviews/"` followed by the review ID.
  The `update_branch` method sends any expected head SHA and token to
  `url + "/update-branch"`.
  The reviewer methods send the token to `url + "/requested_reviewers"`
  or its `/rerequest` endpoint. Writes send the user logins and any team
  slugs to the same destinations.
  Calling `get_review_comments` or `create_review_comment` sends the token to
  `url + "/comments"`. The `get_files` method sends it to `files_url`
  (derived from `url`), and `get_comments` or
  `create_comment` sends it to `comments_url`. Methods on `base.repo` send
  that token to that repository's API URLs, and `update` or `delete` on an
  item in `labels` sends it to that label's `url`.
  """
  let _creds: req.Credentials
  let number: I64
  let title: String
  let body: (String | None)
  let state: String
  let labels: Array[Label] val
  let base: PullRequestBase
  let url: String
  let html_url: String
  let files_url: String
  let comments_url: String
  let merged_at: (String | None)

  new val create(
    creds: req.Credentials,
    number': I64,
    title': String,
    body': (String | None),
    state': String,
    labels': Array[Label] val,
    base': PullRequestBase,
    url': String,
    html_url': String,
    comments_url': String,
    merged_at': (String | None) = None)
  =>
    _creds = creds
    number = number'
    title = title'
    body = body'
    state = state'
    labels = labels'
    base = base'
    url = url'
    html_url = html_url'
    comments_url = comments_url'
    merged_at = merged_at'
    files_url = url + "/files"

  fun update(
    new_title: (String | None) = None,
    new_body: (String | None) = None,
    new_state: (StateOpen | StateClosed | None) = None,
    new_base: (String | None) = None,
    new_maintainer_can_modify: (Bool | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Updates this pull request on GitHub. On success the promise resolves
    to a new `PullRequest`. The original object stays unchanged. Use
    `new_base` to change the target branch. See `UpdatePullRequest` for
    the state and maintainer options. `None` omits a field.
    """
    UpdatePullRequest.by_url(
      url,
      _creds,
      new_title,
      new_body,
      new_state,
      new_base,
      new_maintainer_can_modify)

  fun get_comments()
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    """
    Lists conversation comments on this pull request. Use
    `get_review_comments` for inline code review comments.
    """
    GetIssueComments.by_url(comments_url, _creds)

  fun create_comment(comment: String): Promise[IssueCommentOrError] =>
    """
    Posts a comment in the pull request conversation. Use
    `create_review_comment` for inline code review comments.
    """
    CreateIssueComment.by_url(comments_url, comment, _creds)

  fun get_requested_reviewers(): Promise[RequestedReviewersOrError] =>
    """
    Fetches the users and teams with outstanding review requests. Use
    `get_reviews` to read the reviews themselves.
    """
    GetRequestedReviewers._get(url + "/requested_reviewers", _creds)

  fun request_reviewers(
    reviewers: Array[String] val,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Request reviews from users or teams.
    GitHub sends notifications. Pass user logins and team slugs. For teams
    alone, pass an empty array of logins. Check `get_requested_reviewers`
    and `get_reviews` before retrying.
    """
    _ReviewerWrite(
      url + "/requested_reviewers",
      RequestPullRequestReviewers,
      reviewers,
      _creds,
      team_reviewers)

  fun rerequest_reviewers(
    reviewers: Array[String] val,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Request another review from users or teams.
    GitHub sends notifications. Pass user logins and team slugs. For teams
    alone, pass an empty array of logins. Check `get_requested_reviewers`
    and `get_reviews` before retrying.
    """
    _ReviewerWrite(
      url + "/requested_reviewers",
      RerequestPullRequestReviewers,
      reviewers,
      _creds,
      team_reviewers)

  fun remove_requested_reviewers(
    reviewers: Array[String] val,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Remove outstanding review requests for users or teams.
    Submitted reviews stay intact. Pass user logins and team slugs. For teams
    alone, pass an empty array of logins. Use `get_requested_reviewers`
    to check before retrying.
    """
    _ReviewerWrite(
      url + "/requested_reviewers",
      RemoveRequestedReviewers,
      reviewers,
      _creds,
      team_reviewers)

  fun create_review(action: ReviewAction, commit_id: (String | None) = None)
    : Promise[PullRequestReviewOrError]
  =>
    """
    Submits a new review immediately. Pass the SHA you reviewed to avoid
    reviewing a newer head. Check GitHub before retrying a failed request.
    GitHub can accept the review even if the response fails to convert.
    """
    _WriteReview(url + "/reviews", action, _creds, commit_id)

  fun get_reviews(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
  =>
    """
    Lists reviews of this pull request. A null reviewer causes
    `ConversionFailed` for the page. Use `next_page()` to fetch later reviews.
    """
    GetPullRequestReviews._list(url + "/reviews", _creds, per_page)

  fun get_review(review_id: I64): Promise[PullRequestReviewOrError] =>
    """
    Fetches a review by ID. Call `get_comments` on the review to read its
    inline comments. A null reviewer causes `ConversionFailed`.
    """
    GetPullRequestReview._get(url + "/reviews", review_id, _creds)

  fun get_review_comments(
    sort: PullRequestReviewCommentSort = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    """
    Lists inline review comments on this pull request by creation time in
    ascending order by default. Use `SortByUpdated` and `SortDescending` to
    list the most recently updated comments first.

    Set `since` to an ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`) to request
    comments updated at or after that time. `get_review_comments` omits
    `since` when empty. Use `MakePerPage` to set the page size (GitHub
    defaults to 30 when `per_page` is `None`) and `next_page()` to fetch later
    pages.
    """
    GetRepositoryPullRequestReviewComments._list(
      url + "/comments", _creds, sort, direction, since, per_page)

  fun create_review_comment(
    comment: String,
    commit_id: String,
    path: String,
    target: ReviewCommentTarget)
    : Promise[PullRequestReviewCommentOrError]
  =>
    """
    Creates an inline review comment on this pull request, attaching `comment`
    to `path` at commit `commit_id` using `target` (`LineComment`,
    `MultiLineComment`, or `FileComment`).

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write.
    """
    CreatePullRequestReviewComment._by_url(
      url + "/comments", comment, commit_id, path, target, _creds)

  fun get_files()
    : Promise[(PaginatedList[PullRequestFile] | req.RequestError)]
  =>
    """
    Fetches the files changed in this pull request as a paginated list.
    """
    GetPullRequestFiles.by_url(files_url, _creds)

  fun get_commits(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
  =>
    """
    Lists commits on this pull request as a paginated list. GitHub returns at
    most 250 commits from this endpoint. `PullRequest` omits the head commit
    SHA; to walk commits past that limit, pass `"refs/pull/<number>/head"`
    (or a head commit SHA from another source) as `sha` to
    `Repository.get_commits`, which lists full commit ancestry rather than
    only commits unique to the pull request. When `per_page` is `None`,
    GitHub uses its default page size of 30. Use `MakePerPage` to set a
    different page size, and call `next_page()` on the returned list to fetch
    later pages. A null `commit.author` or `commit.committer` on any commit
    on the page causes `ConversionFailed`.
    """
    _GetPaginatedList[CommitSummary](
      url + "/commits", CommitSummaryJSONConverter, _creds, per_page)

  fun update_branch(expected_head_sha: (String | None) = None)
    : Promise[PullRequestBranchUpdateOrError]
  =>
    """
    Ask GitHub to merge the base tip into this pull request branch.
    Pass the reviewed head SHA to reject a changed head. With `None`,
    GitHub uses the current head. The base branch can still change.
    See `UpdatePullRequestBranch` for permissions and retry guidance.
    Use a trusted `url`. This method sends any token and expected SHA
    to an endpoint under that URL. A query or fragment causes `InvalidURL`.
    """
    UpdatePullRequestBranch._send(url, _creds, expected_head_sha)

  fun merge(
    sha: (String | None) = None,
    merge_method: (MergeMethod | None) = None,
    commit_title: (String | None) = None,
    commit_message: (String | None) = None)
    : Promise[PullRequestMergeResultOrError]
  =>
    """
    Merges this pull request into its base branch. Pass the head SHA you
    reviewed to require that the head still matches. The base branch can
    change. Without a SHA, GitHub can merge the latest head. See
    `MergePullRequest` for the commit options.

    This endpoint cannot merge stacked pull requests or use a merge queue.
    Check GitHub before retrying a failed request.
    """
    MergePullRequest._by_url(
      url + "/merge", _creds, sha, merge_method, commit_title, commit_message)

  fun is_merged(): Promise[req.BoolOrError] =>
    """
    Queries GitHub to check whether this pull request has been merged. The
    returned promise resolves to `true` on HTTP 204 and `false` on HTTP 404.
    GitHub also returns 404 when the pull request or repository does not exist
    or your credentials lack access, so you cannot tell from `false` whether
    the pull request is unmerged, missing, or inaccessible.
    """
    CheckPullRequestMerged._by_url(url + "/merge", _creds)

primitive CheckPullRequestMerged
  """
  Checks whether a pull request has been merged.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    """
    Queries GitHub to check whether pull request `number` in `owner`/`repo`
    has been merged. The returned promise resolves to `true` on HTTP 204 and
    `false` on HTTP 404. GitHub also returns 404 when the pull request or
    repository does not exist or your credentials lack access, so you cannot
    tell from `false` whether the pull request is unmerged, missing, or
    inaccessible. Passing `""`, `"."`, or `".."` for `owner` or `repo`
    resolves the returned promise to `InvalidURL` without opening a
    connection.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    match \exhaustive\ _PullRequestMergeURL(base_url, owner, repo, number)
    | let url: String => _by_url(url, creds)
    | let e: req.InvalidURL => Promise[req.BoolOrError] .> apply(e)
    end

  fun _by_url(url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
    let p = Promise[req.BoolOrError]
    let r = req.BoolResultReceiver(p)
    req.CheckRequester(creds, url, r)
    p

primitive GetPullRequest
  """
  Fetches a single pull request by owner, repo, and number.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials): Promise[PullRequestOrError]
  =>
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials): Promise[PullRequestOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
      "{/owner}{/repo}/pulls{/number}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      let u: String val = tpl.expand(vars)
      by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[PullRequestOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials
  ): Promise[PullRequestOrError]
  =>
    """
    Fetches a pull request from a URL.
    """
    let p = Promise[PullRequestOrError]
    let r = req.ResultReceiver[PullRequest](p, PullRequestJSONConverter)

    req.JSONRequester.get(creds, url, r)
    p

primitive SortByPopularity
  """
  Sort pull requests by the number of comments.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "popularity"

primitive SortByLongRunning
  """
  Request GitHub's long-running pull requests in creation order.
  With `StateAll`, GitHub can include pull requests that closed within
  minutes. To enforce an age or activity cutoff, get the creation and
  update dates from another source. `PullRequest` omits those dates.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "long-running"

type PullRequestSort is
  (SortByCreated | SortByUpdated | SortByPopularity | SortByLongRunning)
  """
  Controls how GitHub orders a repository's pull requests.
  """

primitive _PullRequestListQueryParams
  fun apply(
    state: IssueState,
    head: String,
    base: String,
    sort: PullRequestSort,
    direction: SortDirection,
    per_page: (PerPage | None))
    : String val
  =>
    let params =
      recover val
        let p = Array[(String, String)]
        p.push(("state", state.query_value()))
        p.push(("sort", sort.query_value()))
        p.push(("direction", direction.query_value()))
        if head.size() > 0 then p.push(("head", head)) end
        if base.size() > 0 then p.push(("base", base)) end
        match per_page
        | let n: PerPage => p.push(("per_page", n().string()))
        end
        p
      end
    req.QueryParams(params)

primitive GetRepositoryPullRequests
  """
  Lists pull requests in a repository as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    state: IssueState = StateOpen,
    head: String = "",
    base: String = "",
    sort: PullRequestSort = SortByCreated,
    direction: SortDirection = SortDescending,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequest] | req.RequestError)]
  =>
    """
    Lists open pull requests by default, newest first. Use `StateClosed`
    or `StateAll` to change the state filter. Set `head` to `owner:branch`
    and `base` to the target branch name. An empty string omits that filter.

    Every sort defaults to descending order. Pass `SortAscending` to reverse
    it. Use `MakePerPage` to set the page size and `next_page()` to fetch
    the next page. A null `base.user` causes `ConversionFailed` for the page.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      state,
      head,
      base,
      sort,
      direction,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    state: IssueState = StateOpen,
    head: String = "",
    base: String = "",
    sort: PullRequestSort = SortByCreated,
    direction: SortDirection = SortDescending,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequest] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/pulls")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      let params =
        _PullRequestListQueryParams(
          state, head, base, sort, direction, per_page)
      GetRepositoryPullRequests.by_url(tpl.expand(vars) + params, creds)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[PullRequest] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials)
    : Promise[(PaginatedList[PullRequest] | req.RequestError)]
  =>
    """
    Fetches pull requests from a trusted API URL. If your credentials
    include a token, the request sends it to that URL.
    """
    _GetPaginatedPullRequests(url, creds)

primitive _GetPaginatedPullRequests
  fun apply(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequest] | req.RequestError)]
  =>
    _GetPaginatedList[PullRequest](
      url, PullRequestJSONConverter, creds, per_page)

primitive PullRequestJSONConverter is
  req.JSONConverter[PullRequest]
  """
  Converts a JSON object from the pulls API into a PullRequest.

  Use trusted JSON when supplying credentials with a token. Calling methods
  on the returned `PullRequest` sends that token to `url`, `url + "/merge"`,
  `url + "/commits"`, `url + "/comments"`, `files_url` (derived from `url`),
  `comments_url`, `url + "/reviews"`, `url + "/requested_reviewers"` or
  endpoints under those review and reviewer URLs.
  The `update_branch` method sends any expected head SHA and token to
  `url + "/update-branch"`.
  Methods on `base.repo` send the token to that repository's API URLs. Calling
  `update` or `delete` on any item in `labels` sends it to that label's `url`.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials): PullRequest ?
  =>
    """
    Builds a PullRequest from its JSON representation. A missing or null
    `merged_at` gives `None`. Any other value must be a string.
    """
    let number = json("number").as_i64()?
    let title = json("title").as_string()?
    let body =
      JSONNavUtil.string_or_none(json("body"))?
    let state = json("state").as_string()?

    let labels = recover trn Array[Label] end
    for i in json("labels").as_array()?.values() do
      let l =
        LabelJSONConverter(JSONNav(i), creds)?
      labels.push(l)
    end

    let base =
      PullRequestBaseJSONConverter(
        json("base"), creds)?

    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let comments_url =
      json("comments_url").as_string()?

    let merged_at_json = json("merged_at")
    let merged_at =
      if _JSONAbsentOrNull(merged_at_json) then
        None
      else
        merged_at_json.as_string()?
      end

    PullRequest(
      creds,
      number,
      title,
      body,
      state,
      consume labels,
      base,
      url,
      html_url,
      comments_url,
      merged_at)
