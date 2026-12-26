use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type IssueCommentOrError is (IssueComment | req.RequestError)

class val IssueComment
  """
  A conversation comment on an issue or pull request. Inline review comments
  on pull request code use `PullRequestReviewComment`.

  If you construct a comment or convert JSON yourself, use a trusted API
  URL. If your credentials include a token, `update` and `delete` send it
  to `url`.
  """
  let _creds: req.Credentials
  let body: String
  let url: String
  let html_url: String
  let issue_url: String

  new val create(
    creds: req.Credentials,
    body': String,
    url': String,
    html_url': String,
    issue_url': String)
  =>
    _creds = creds
    body = body'
    url = url'
    html_url = html_url'
    issue_url = issue_url'

  fun update(new_body: String): Promise[IssueCommentOrError] =>
    """
    Replaces the body of this comment and returns the updated comment.
    The original `IssueComment` stays unchanged.
    """
    UpdateIssueComment.by_url(url, new_body, _creds)

  fun delete(): Promise[req.DeletedOrError] =>
    """
    Deletes this comment from its issue or pull request.
    """
    DeleteIssueComment.by_url(url, _creds)

primitive GetIssueComment
  """
  Fetches a conversation comment on an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    comment_id: I64,
    creds: req.Credentials)
    : Promise[IssueCommentOrError]
  =>
    """
    Pass the comment ID from the comment's API URL. The issue or pull
    request number identifies the conversation as a whole.
    """
    _apply_at("https://api.github.com", owner, repo, comment_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    comment_id: I64,
    creds: req.Credentials)
    : Promise[IssueCommentOrError]
  =>
    match \exhaustive\ _IssueCommentURL(base_url, owner, repo, comment_id)
    | let u: String => by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[IssueCommentOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials)
    : Promise[IssueCommentOrError]
  =>
    """
    Fetches the comment at a trusted API URL. The request includes the
    token in `creds` if present.
    """
    let p = Promise[IssueCommentOrError]
    let r = req.ResultReceiver[IssueComment](p, IssueCommentJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

primitive UpdateIssueComment
  """
  Replaces the body of a conversation comment on an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    comment_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[IssueCommentOrError]
  =>
    """
    Pass the comment ID from the comment's API URL. The issue or pull
    request number identifies the conversation as a whole.
    """
    _apply_at("https://api.github.com", owner, repo, comment_id, body, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    comment_id: I64,
    body: String,
    creds: req.Credentials)
    : Promise[IssueCommentOrError]
  =>
    match \exhaustive\ _IssueCommentURL(base_url, owner, repo, comment_id)
    | let u: String => by_url(u, body, creds)
    | let e: ut.URITemplateParseError =>
      Promise[IssueCommentOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    body: String,
    creds: req.Credentials)
    : Promise[IssueCommentOrError]
  =>
    """
    Updates the comment at a trusted API URL. The request includes the
    token in `creds` if present.
    """
    let p = Promise[IssueCommentOrError]
    let r = req.ResultReceiver[IssueComment](p, IssueCommentJSONConverter)
    let json = JSONObject.update("body", body).print()
    req.JSONRequester.patch(creds, url, consume json, r)
    p

primitive DeleteIssueComment
  """
  Deletes a conversation comment from an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    comment_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass the comment ID from the comment's API URL. The issue or pull
    request number identifies the conversation as a whole.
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
    match \exhaustive\ _IssueCommentURL(base_url, owner, repo, comment_id)
    | let u: String => by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[req.DeletedOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Deletes the comment at a trusted API URL. The request includes the
    token in `creds` if present.
    """
    let p = Promise[req.DeletedOrError]
    req.NoContentRequester.delete(creds, url, req.DeletedResultReceiver(p))
    p

primitive GetRepositoryIssueComments
  """
  Lists conversation comments across a repository's issues and pull requests.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    sort: (SortByCreated | SortByUpdated) = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    """
    Lists conversation comments across issues and pull requests, excluding
    inline code review comments (use `GetRepositoryPullRequestReviewComments`
    for inline review comments). The default order is oldest creation time
    first. Use `SortByUpdated` and `SortDescending` to list the most
    recently updated comments first.

    Set `since` to an ISO 8601 timestamp to request comments updated after
    that time. An empty string omits the filter. Use `MakePerPage` to set
    the page size and `next_page()` to fetch the next page.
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
    sort: (SortByCreated | SortByUpdated) = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    _list(
      _IssueCommentURL(base_url, owner, repo),
      creds,
      sort,
      direction,
      since,
      per_page)

  fun _list(
    url: (String | ut.URITemplateParseError),
    creds: req.Credentials,
    sort: (SortByCreated | SortByUpdated),
    direction: SortDirection,
    since: String,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    match \exhaustive\ url
    | let u: String =>
      let params =
        recover val
          let p = Array[(String, String)]
          p.push(("sort", sort.query_value()))
          p.push(("direction", direction.query_value()))
          if since.size() > 0 then p.push(("since", since)) end
          match per_page
          | let n: PerPage => p.push(("per_page", n().string()))
          end
          p
        end
      GetIssueComments.by_url(u + req.QueryParams(params), creds)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[IssueComment] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

primitive _IssueCommentURL
  """
  GitHub's `issue_comment_url` uses `number` for the comment ID.
  Leave it unset to address the repository's comment collection.
  """
  fun apply(
    base_url: String,
    owner: String,
    repo: String,
    comment_id: (I64 | None) = None)
    : (String | ut.URITemplateParseError)
  =>
    let vars = ut.URITemplateVariables
      .> set("owner", owner)
      .> set("repo", repo)
    expand(
      base_url + "/repos{/owner}{/repo}/issues/comments{/number}",
      comment_id,
      vars)

  fun expand(
    template: String,
    comment_id: (I64 | None) = None,
    vars: ut.URITemplateVariables = ut.URITemplateVariables)
    : (String | ut.URITemplateParseError)
  =>
    match \exhaustive\ ut.URITemplateParse(template)
    | let tpl: ut.URITemplate =>
      match comment_id
      | let id: I64 => vars.set("number", id.string())
      end
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => e
    end

primitive CreateIssueComment
  """
  Posts a conversation comment on an issue or pull request. Use
  `CreatePullRequestReviewComment` for inline code review comments.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    comment: String,
    creds: req.Credentials): Promise[IssueCommentOrError]
  =>
    _apply_at("https://api.github.com", owner, repo, number, comment, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    comment: String,
    creds: req.Credentials): Promise[IssueCommentOrError]
  =>
    let u = IssueCommentsURL._at(base_url, owner, repo, number)

    match \exhaustive\ u
    | let u': String =>
      by_url(u', comment, creds)
    | let e: ut.URITemplateParseError =>
      Promise[IssueCommentOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    comment: String,
    creds: req.Credentials): Promise[IssueCommentOrError]
  =>
    """
    Creates a comment at the given URL.
    """
    let p = Promise[IssueCommentOrError]
    let r = req.ResultReceiver[IssueComment](p, IssueCommentJSONConverter)

    let json = JSONObject.update("body", comment).print()
    req.JSONRequester.post(
      creds, url, consume json, r)
    p

primitive GetIssueComments
  """
  Lists conversation comments on an issue or pull request as a paginated
  list. Use `GetPullRequestReviewComments` for inline code review comments.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    let u = IssueCommentsURL._at(base_url, owner, repo, number)

    match \exhaustive\ u
    | let u': String =>
      by_url(u', creds)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[IssueComment] | req.RequestError)] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials
  ): Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    """
    Fetches issue comments from a URL as a paginated list.
    """
    let plc =
      PaginatedListJSONConverter[IssueComment](IssueCommentJSONConverter)
    let p = Promise[(PaginatedList[IssueComment] | req.RequestError)]
    let r = PaginatedResultReceiver[IssueComment](p, plc)

    req.LinkedJSONRequester(creds, url, r)
    p

primitive IssueCommentsURL
  """
  Builds the conversation comments URL from the owner, repository name,
  and issue or pull request number.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64
  ): (String | ut.URITemplateParseError)
  =>
    _at("https://api.github.com", owner, repo, number)

  fun _at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64
  ): (String | ut.URITemplateParseError)
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
      "{/owner}{/repo}/issues{/number}/comments")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      tpl.expand(vars)
    | let e: ut.URITemplateParseError =>
      e
    end

primitive IssueCommentJSONConverter is
  req.JSONConverter[IssueComment]
  """
  Converts a JSON object into an IssueComment.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials): IssueComment ?
  =>
    """
    Builds an IssueComment from its JSON representation.
    """
    let body = json("body").as_string()?
    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let issue_url = json("issue_url").as_string()?

    IssueComment(creds, body, url, html_url, issue_url)
