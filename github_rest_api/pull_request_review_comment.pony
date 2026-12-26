use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type PullRequestReviewCommentOrError is
  (PullRequestReviewComment | req.RequestError)
  """
  The result of an operation that fetches, creates, replies to, or updates a
  `PullRequestReviewComment`.
  """

type PullRequestReviewCommentSort is (SortByCreated | SortByUpdated)
  """
  Controls how GitHub orders pull request review comments.
  """

primitive DiffSideLeft
  """
  Targets the deletion side (`LEFT`) of a split pull request diff.
  """
  fun json_value(): String val =>
    """
    Returns the JSON value for this diff side.
    """
    "LEFT"

primitive DiffSideRight
  """
  Targets the addition side (`RIGHT`) of a split pull request diff.
  """
  fun json_value(): String val =>
    """
    Returns the JSON value for this diff side.
    """
    "RIGHT"

type DiffSide is (DiffSideLeft | DiffSideRight)
  """
  Selects which side of a split pull request diff a review comment targets.
  """

class val LineComment
  """
  Targets a single line in a pull request diff when creating a review comment.
  `line` is the line number in the file on `side` (`DiffSideRight` by
  default). GitHub validates that `line` falls within the pull request's diff
  hunk and responds with HTTP 422 otherwise.
  """
  let line: I64
  let side: DiffSide

  new val create(line': I64, side': DiffSide = DiffSideRight) =>
    """
    Creates a single-line review comment target for `line'` on `side'`.
    """
    line = line'
    side = side'

class val MultiLineComment
  """
  Targets a multi-line range in a pull request diff when creating a review
  comment, starting at `start_line` and ending at `line` on `side`
  (`DiffSideRight` by default). When `start_side` is `None`, the request uses
  `side` for both ends of the range. GitHub validates diff-hunk
  line ranges on the server and responds with HTTP 422 on invalid ranges.
  """
  let start_line: I64
  let line: I64
  let side: DiffSide
  let start_side: (DiffSide | None)

  new val create(
    start_line': I64,
    line': I64,
    side': DiffSide = DiffSideRight,
    start_side': (DiffSide | None) = None)
  =>
    """
    Creates a multi-line review comment target from `start_line'` to `line'`.
    """
    start_line = start_line'
    line = line'
    side = side'
    start_side = start_side'

primitive FileComment
  """
  Targets an entire file (`"subject_type": "file"`) rather than a diff line
  when creating a pull request review comment.
  """

type ReviewCommentTarget is (LineComment | MultiLineComment | FileComment)
  """
  Specifies where a new pull request review comment attaches: a single diff
  line (`LineComment`), a multi-line diff range (`MultiLineComment`), or the
  entire file (`FileComment`).
  """

class val PullRequestReviewComment
  """
  An inline review comment on a pull request diff or file. You can edit it
  with `update`, remove it with `delete`, or post a threaded reply with
  `reply`.

  `pull_request_review_id`, `in_reply_to_id`, `user`, `line`, `original_line`,
  `start_line`, `original_start_line`, `side`, `start_side`, and
  `subject_type` are `None` when GitHub omits the field or returns null (for
  example, `user` for a deleted account, `line` on an outdated comment,
  `in_reply_to_id` on a top-level comment, or `pull_request_review_id` on a
  legacy comment).

  If you construct a review comment or convert JSON yourself, use trusted
  values for `url` and `pull_request_url`. If your credentials include a
  token, `update` and `delete` send that token to `url`, and `reply` sends it
  to `pull_request_url + "/comments/" + id.string() + "/replies"`.
  """
  let _creds: req.Credentials
  let id: I64
  let node_id: String
  let url: String
  let html_url: String
  let pull_request_url: String
  let pull_request_review_id: (I64 | None)
  let in_reply_to_id: (I64 | None)
  let diff_hunk: String
  let path: String
  let commit_id: String
  let original_commit_id: String
  let user: (User | None)
  let body: String
  let line: (I64 | None)
  let original_line: (I64 | None)
  let start_line: (I64 | None)
  let original_start_line: (I64 | None)
  let side: (String | None)
  let start_side: (String | None)
  let subject_type: (String | None)
  let author_association: String
  let created_at: String
  let updated_at: String

  new val create(
    creds: req.Credentials,
    id': I64,
    node_id': String,
    url': String,
    html_url': String,
    pull_request_url': String,
    pull_request_review_id': (I64 | None),
    in_reply_to_id': (I64 | None),
    diff_hunk': String,
    path': String,
    commit_id': String,
    original_commit_id': String,
    user': (User | None),
    body': String,
    line': (I64 | None),
    original_line': (I64 | None),
    start_line': (I64 | None),
    original_start_line': (I64 | None),
    side': (String | None),
    start_side': (String | None),
    subject_type': (String | None),
    author_association': String,
    created_at': String,
    updated_at': String)
  =>
    """
    Creates a `PullRequestReviewComment`. Pass trusted `url'` and
    `pull_request_url'` values; if `creds` includes a token, `update` and
    `delete` send that token to `url'` and `reply` sends it to
    `pull_request_url' + "/comments/" + id'.string() + "/replies"`.
    """
    _creds = creds
    id = id'
    node_id = node_id'
    url = url'
    html_url = html_url'
    pull_request_url = pull_request_url'
    pull_request_review_id = pull_request_review_id'
    in_reply_to_id = in_reply_to_id'
    diff_hunk = diff_hunk'
    path = path'
    commit_id = commit_id'
    original_commit_id = original_commit_id'
    user = user'
    body = body'
    line = line'
    original_line = original_line'
    start_line = start_line'
    original_start_line = original_start_line'
    side = side'
    start_side = start_side'
    subject_type = subject_type'
    author_association = author_association'
    created_at = created_at'
    updated_at = updated_at'

  fun update(new_body: String): Promise[PullRequestReviewCommentOrError] =>
    """
    Replaces the text of this review comment on GitHub and resolves to a new
    `PullRequestReviewComment`. The original object stays unchanged.

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write.
    """
    UpdatePullRequestReviewComment._by_url(url, new_body, _creds)

  fun delete(): Promise[req.DeletedOrError] =>
    """
    Permanently deletes this review comment from GitHub.
    """
    DeletePullRequestReviewComment._by_url(url, _creds)

  fun reply(comment: String): Promise[PullRequestReviewCommentOrError] =>
    """
    Posts `comment` as a reply to this review comment on GitHub. GitHub
    requires the target comment to be a top-level review comment (one whose
    `in_reply_to_id` is `None`).

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write.
    """
    CreatePullRequestReviewCommentReply._by_url(
      pull_request_url + "/comments/" + id.string() + "/replies",
      comment,
      _creds)

primitive PullRequestReviewCommentJSONConverter
  is req.JSONConverter[PullRequestReviewComment]
  """
  Converts a JSON object from the pull request review comments API into a
  `PullRequestReviewComment`.

  Use trusted JSON when supplying credentials with a token. Calling `update`
  or `delete` on the returned `PullRequestReviewComment` sends that token to
  `url`, and calling `reply` sends it to
  `pull_request_url + "/comments/" + id.string() + "/replies"`.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials)
    : PullRequestReviewComment ?
  =>
    """
    Builds a `PullRequestReviewComment` from its JSON representation.
    """
    let id = json("id").as_i64()?
    let node_id = json("node_id").as_string()?
    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let pull_request_url = json("pull_request_url").as_string()?
    let pull_request_review_id = _optional_i64(json("pull_request_review_id"))?
    let in_reply_to_id = _optional_i64(json("in_reply_to_id"))?
    let diff_hunk = json("diff_hunk").as_string()?
    let path = json("path").as_string()?
    let commit_id = json("commit_id").as_string()?
    let original_commit_id = json("original_commit_id").as_string()?
    let user = _optional_user(json("user"), creds)?
    let body = json("body").as_string()?
    let line = _optional_i64(json("line"))?
    let original_line = _optional_i64(json("original_line"))?
    let start_line = _optional_i64(json("start_line"))?
    let original_start_line = _optional_i64(json("original_start_line"))?
    let side = _optional_string(json("side"))?
    let start_side = _optional_string(json("start_side"))?
    let subject_type = _optional_string(json("subject_type"))?
    let author_association = json("author_association").as_string()?
    let created_at = json("created_at").as_string()?
    let updated_at = json("updated_at").as_string()?

    PullRequestReviewComment(
      creds,
      id,
      node_id,
      url,
      html_url,
      pull_request_url,
      pull_request_review_id,
      in_reply_to_id,
      diff_hunk,
      path,
      commit_id,
      original_commit_id,
      user,
      body,
      line,
      original_line,
      start_line,
      original_start_line,
      side,
      start_side,
      subject_type,
      author_association,
      created_at,
      updated_at)

  fun _optional_i64(nav: JSONNav): (I64 | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_i64()? end

  fun _optional_string(nav: JSONNav): (String | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_string()? end

  fun _optional_user(nav: JSONNav, creds: req.Credentials): (User | None) ? =>
    if _JSONAbsentOrNull(nav) then None else UserJSONConverter(nav, creds)? end

primitive GetRepositoryPullRequestReviewComments
  """
  Lists inline review comments across all pull requests in a repository as a
  paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    sort: PullRequestReviewCommentSort = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    """
    Lists inline review comments across pull requests in `owner`/`repo` by
    creation time in ascending order by default. Use `SortByUpdated` and
    `SortDescending` to list the most recently updated comments first.

    Set `since` to an ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`) to request
    comments updated at or after that time.
    `GetRepositoryPullRequestReviewComments` omits `since` when empty. Use
    `MakePerPage` to set the page size (GitHub defaults to 30 when `per_page`
    is `None`) and `next_page()` to fetch later pages. Passing `""`, `"."`,
    or `".."` for `owner` or `repo` resolves the returned promise to
    `InvalidURL` without opening a connection.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      sort,
      direction,
      since,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    sort: PullRequestReviewCommentSort = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    match \exhaustive\ _ReviewCommentURL.repo_list_url(base_url, owner, repo)
    | let u: String => _list(u, creds, sort, direction, since, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
        .> apply(e)
    end

  fun _list(
    url: String,
    creds: req.Credentials,
    sort: PullRequestReviewCommentSort,
    direction: SortDirection,
    since: String,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    let query = _ReviewCommentListQueryParams(sort, direction, since, per_page)
    _GetPaginatedList[PullRequestReviewComment](
      url + query, PullRequestReviewCommentJSONConverter, creds)

primitive GetPullRequestReviewComments
  """
  Lists inline review comments on a single pull request as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    sort: PullRequestReviewCommentSort = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    """
    Lists inline review comments on pull request `number` in `owner`/`repo`
    by creation time in ascending order by default. Use `SortByUpdated` and
    `SortDescending` to list the most recently updated comments first.

    Set `since` to an ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`) to request
    comments updated at or after that time. `GetPullRequestReviewComments`
    omits `since` when empty. Use `MakePerPage` to set the page size (GitHub
    defaults to 30 when `per_page` is `None`) and `next_page()` to fetch later
    pages. Passing `""`, `"."`, or `".."` for `owner` or `repo` resolves the
    returned promise to `InvalidURL` without opening a connection.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      creds,
      sort,
      direction,
      since,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    sort: PullRequestReviewCommentSort = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    match \exhaustive\
      _ReviewCommentURL.pr_list_url(base_url, owner, repo, number)
    | let u: String =>
      GetRepositoryPullRequestReviewComments._list(
        u, creds, sort, direction, since, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
        .> apply(e)
    end

primitive GetPullRequestReviewComment
  """
  Fetches a single pull request review comment by comment ID.
  """
  fun apply(
    owner: String,
    repo: String,
    comment_id: I64,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    """
    Fetches pull request review comment `comment_id` in `owner`/`repo`.
    Passing `""`, `"."`, or `".."` for `owner` or `repo` resolves the returned
    promise to `InvalidURL` without opening a connection.
    """
    _apply_at("https://api.github.com", owner, repo, comment_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    comment_id: I64,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    match \exhaustive\
      _ReviewCommentURL.item_url(base_url, owner, repo, comment_id)
    | let u: String => _by_url(u, creds)
    | let e: req.InvalidURL =>
      Promise[PullRequestReviewCommentOrError] .> apply(e)
    end

  fun _by_url(
    url: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    let p = Promise[PullRequestReviewCommentOrError]
    let r =
      req.ResultReceiver[PullRequestReviewComment](
        p, PullRequestReviewCommentJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

primitive CreatePullRequestReviewComment
  """
  Creates an inline review comment on a pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    body: String,
    commit_id: String,
    path: String,
    target: ReviewCommentTarget,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    """
    Creates an inline review comment on pull request `number` in
    `owner`/`repo`, attaching `body` to `path` at commit `commit_id` using
    `target` (`LineComment`, `MultiLineComment`, or `FileComment`). To post a
    reply to an existing review comment, use
    `CreatePullRequestReviewCommentReply` or `PullRequestReviewComment.reply`.

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write. Passing `""`,
    `"."`, or `".."` for `owner` or `repo` resolves the returned promise to
    `InvalidURL` without opening a connection.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      body,
      commit_id,
      path,
      target,
      creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    body: String,
    commit_id: String,
    path: String,
    target: ReviewCommentTarget,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    match \exhaustive\
      _ReviewCommentURL.pr_list_url(base_url, owner, repo, number)
    | let u: String => _by_url(u, body, commit_id, path, target, creds)
    | let e: req.InvalidURL =>
      Promise[PullRequestReviewCommentOrError] .> apply(e)
    end

  fun _by_url(
    url: String,
    body: String,
    commit_id: String,
    path: String,
    target: ReviewCommentTarget,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    let p = Promise[PullRequestReviewCommentOrError]
    let r =
      req.ResultReceiver[PullRequestReviewComment](
        p, PullRequestReviewCommentJSONConverter)
    let json = _ReviewCommentCreateBody(body, commit_id, path, target)
    req.JSONRequester.post(creds, url, consume json, r)
    p

primitive CreatePullRequestReviewCommentReply
  """
  Creates a reply to an existing pull request review comment.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    comment_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    """
    Posts `body` as a reply to review comment `comment_id` on pull request
    `number` in `owner`/`repo`. GitHub requires `comment_id` to identify a
    top-level review comment (one whose `in_reply_to_id` is `None`).

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write. Passing `""`,
    `"."`, or `".."` for `owner` or `repo` resolves the returned promise to
    `InvalidURL` without opening a connection.
    """
    _apply_at(
      "https://api.github.com", owner, repo, number, comment_id, body, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    comment_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    match \exhaustive\
      _ReviewCommentURL.reply_url(base_url, owner, repo, number, comment_id)
    | let u: String => _by_url(u, body, creds)
    | let e: req.InvalidURL =>
      Promise[PullRequestReviewCommentOrError] .> apply(e)
    end

  fun _by_url(
    url: String,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    let p = Promise[PullRequestReviewCommentOrError]
    let r =
      req.ResultReceiver[PullRequestReviewComment](
        p, PullRequestReviewCommentJSONConverter)
    let json = JSONObject.update("body", body).print()
    req.JSONRequester.post(creds, url, consume json, r)
    p

primitive UpdatePullRequestReviewComment
  """
  Replaces the text of an existing pull request review comment.
  """
  fun apply(
    owner: String,
    repo: String,
    comment_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    """
    Replaces the text of pull request review comment `comment_id` in
    `owner`/`repo` with `body`.

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write. Passing `""`,
    `"."`, or `".."` for `owner` or `repo` resolves the returned promise to
    `InvalidURL` without opening a connection.
    """
    _apply_at("https://api.github.com", owner, repo, comment_id, body, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    comment_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    match \exhaustive\
      _ReviewCommentURL.item_url(base_url, owner, repo, comment_id)
    | let u: String => _by_url(u, body, creds)
    | let e: req.InvalidURL =>
      Promise[PullRequestReviewCommentOrError] .> apply(e)
    end

  fun _by_url(
    url: String,
    body: String,
    creds: req.Credentials)
    : Promise[PullRequestReviewCommentOrError]
  =>
    let p = Promise[PullRequestReviewCommentOrError]
    let r =
      req.ResultReceiver[PullRequestReviewComment](
        p, PullRequestReviewCommentJSONConverter)
    let json = JSONObject.update("body", body).print()
    req.JSONRequester.patch(creds, url, consume json, r)
    p

primitive DeletePullRequestReviewComment
  """
  Permanently deletes a pull request review comment.
  """
  fun apply(
    owner: String,
    repo: String,
    comment_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Permanently deletes pull request review comment `comment_id` in
    `owner`/`repo`. Passing `""`, `"."`, or `".."` for `owner` or `repo`
    resolves the returned promise to `InvalidURL` without opening a
    connection.
    """
    _apply_at("https://api.github.com", owner, repo, comment_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    comment_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    match \exhaustive\
      _ReviewCommentURL.item_url(base_url, owner, repo, comment_id)
    | let u: String => _by_url(u, creds)
    | let e: req.InvalidURL => Promise[req.DeletedOrError] .> apply(e)
    end

  fun _by_url(url: String, creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    req.NoContentRequester.delete(creds, url, req.DeletedResultReceiver(p))
    p

primitive _ReviewCommentURL
  fun repo_list_url(
    base_url: String,
    owner: String,
    repo: String)
    : (String | req.InvalidURL)
  =>
    _expand(base_url + "/repos{/owner}{/repo}/pulls/comments", owner, repo)

  fun pr_list_url(
    base_url: String,
    owner: String,
    repo: String,
    number: I64)
    : (String | req.InvalidURL)
  =>
    _expand(
      base_url + "/repos{/owner}{/repo}/pulls{/number}/comments",
      owner,
      repo,
      number)

  fun item_url(
    base_url: String,
    owner: String,
    repo: String,
    comment_id: I64)
    : (String | req.InvalidURL)
  =>
    _expand(
      base_url + "/repos{/owner}{/repo}/pulls/comments{/comment_id}",
      owner,
      repo
      where comment_id = comment_id)

  fun reply_url(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    comment_id: I64)
    : (String | req.InvalidURL)
  =>
    _expand(
      base_url +
        "/repos{/owner}{/repo}/pulls{/number}/comments{/comment_id}/replies",
      owner,
      repo,
      number,
      comment_id)

  fun _expand(
    template: String,
    owner: String,
    repo: String,
    number: (I64 | None) = None,
    comment_id: (I64 | None) = None)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(template)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      match \exhaustive\ number
      | let n: I64 => vars.set("number", n.string())
      | None => None
      end
      match \exhaustive\ comment_id
      | let id: I64 => vars.set("comment_id", id.string())
      | None => None
      end
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

primitive _ReviewCommentListQueryParams
  fun apply(
    sort: PullRequestReviewCommentSort,
    direction: SortDirection,
    since: String,
    per_page: (PerPage | None))
    : String val
  =>
    let params =
      recover val
        let p = Array[(String, String)]
        p.push(("sort", sort.query_value()))
        p.push(("direction", direction.query_value()))
        if since.size() > 0 then p.push(("since", since)) end
        match \exhaustive\ per_page
        | let n: PerPage => p.push(("per_page", n().string()))
        | None => None
        end
        p
      end
    req.QueryParams(params)

primitive _ReviewCommentCreateBody
  fun apply(
    body: String,
    commit_id: String,
    path: String,
    target: ReviewCommentTarget)
    : String iso^
  =>
    var obj = JSONObject
      .update("body", body)
      .update("commit_id", commit_id)
      .update("path", path)
    match \exhaustive\ target
    | let lc: LineComment =>
      obj = obj
        .update("line", lc.line)
        .update("side", lc.side.json_value())
    | let mlc: MultiLineComment =>
      obj = obj
        .update("start_line", mlc.start_line)
        .update("line", mlc.line)
        .update("side", mlc.side.json_value())
      match \exhaustive\ mlc.start_side
      | let s: DiffSide => obj = obj.update("start_side", s.json_value())
      | None => obj = obj.update("start_side", mlc.side.json_value())
      end
    | FileComment =>
      obj = obj.update("subject_type", "file")
    end
    obj.print()
