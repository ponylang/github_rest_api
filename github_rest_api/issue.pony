use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type IssueOrError is (Issue | req.RequestError)

primitive StateOpen
  """
  Filter to open issues.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this issue state.
    """
    "open"

primitive StateClosed
  """
  Filter to closed issues.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this issue state.
    """
    "closed"

primitive StateAll
  """
  Include both open and closed issues.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this issue state.
    """
    "all"

type IssueState is (StateOpen | StateClosed | StateAll)
  """
  Controls which issue states are returned when listing repository issues.
  """

primitive SortByCreated
  """
  Sort issues by creation time.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "created"

primitive SortByUpdated
  """
  Sort issues by last update time.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "updated"

primitive SortByComments
  """
  Sort issues by number of comments.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "comments"

type IssueSort is (SortByCreated | SortByUpdated | SortByComments)
  """
  Controls how issues are sorted when listing repository issues.
  """

primitive SortAscending
  """
  Sort in ascending order (oldest first for time-based sorts,
  fewest first for comment count).
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort direction.
    """
    "asc"

primitive SortDescending
  """
  Sort in descending order (newest first for time-based sorts,
  most first for comment count).
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort direction.
    """
    "desc"

type SortDirection is (SortAscending | SortDescending)
  """
  Controls the ordering direction when listing repository issues.
  """

class val Issue
  """
  A GitHub issue. Provides convenience methods to create comments
  and list existing comments on this issue. The `pull_request` field
  is present when the issue is actually a pull request.
  """
  let _creds: req.Credentials
  let number: I64
  let title: String
  let user: User
  let labels: Array[Label] val
  let state: (String | None)
  let body: (String | None)
  let pull_request: (IssuePullRequest | None)
  let url: String
  let repository_url: String
  let labels_url: String
  let comments_url: String
  let events_url: String
  let html_url: String

  new val create(
    creds: req.Credentials,
    url': String,
    repository_url': String,
    labels_url': String,
    comments_url': String,
    events_url': String,
    html_url': String,
    number': I64,
    title': String,
    user': User,
    labels': Array[Label] val,
    state': (String | None),
    body': (String | None),
    pull_request': (IssuePullRequest | None) = None)
  =>
    _creds = creds
    url = url'
    repository_url = repository_url'
    labels_url = labels_url'
    comments_url = comments_url'
    events_url = events_url'
    html_url = html_url'
    number = number'
    title = title'
    user = user'
    labels = labels'
    state = state'
    body = body'
    pull_request = pull_request'

  fun create_comment(
    comment: String): Promise[IssueCommentOrError]
  =>
    """
    Creates a new comment on this issue.
    """
    CreateIssueComment.by_url(
      comments_url, comment, _creds)

  fun get_comments()
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    """
    Fetches the comments on this issue as a paginated list.
    """
    GetIssueComments.by_url(comments_url, _creds)

primitive GetIssue
  """
  Fetches a single issue by owner, repo, and number.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials): Promise[IssueOrError]
  =>
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials): Promise[IssueOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
      "{/owner}{/repo}/issues{/number}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      let u: String val = tpl.expand(vars)
      by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[IssueOrError] .> apply(
        req.RequestError(
          where message' = e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials): Promise[IssueOrError]
  =>
    """
    Fetches an issue from a URL.
    """
    let p = Promise[IssueOrError]
    let receiver =
      req.ResultReceiver[Issue](
        creds, p, IssueJSONConverter)

    req.JSONRequester.get(creds, url, receiver)
    p

primitive _IssueListQueryParams
  """
  Builds the query string for listing a repository's issues. The string always
  has `state`, `sort`, and `direction`. It has `labels` and `since` only when
  they are not empty, and `per_page` only when `per_page` is a `PerPage`.
  """
  fun apply(
    labels: String,
    state: IssueState,
    sort: IssueSort,
    direction: SortDirection,
    since: String,
    per_page: (PerPage | None))
    : String val
  =>
    let params =
      recover val
        let p = Array[(String, String)]
        p.push(("state", state.query_value()))
        p.push(("sort", sort.query_value()))
        p.push(("direction", direction.query_value()))
        if labels.size() > 0 then
          p.push(("labels", labels))
        end
        if since.size() > 0 then
          p.push(("since", since))
        end
        match \exhaustive\ per_page
        | let n: PerPage =>
          p.push(("per_page", n().string()))
        | None => None
        end
        p
      end
    req.QueryParams(params)

primitive GetRepositoryIssues
  """
  Lists issues in a repository as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    labels: String = "",
    state: IssueState = StateOpen,
    sort: IssueSort = SortByCreated,
    direction: SortDirection = SortDescending,
    since: String = "",
    per_page: (PerPage | None) = None
  ): Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    Lists issues in a repository as a paginated list.

    `labels` is a comma-separated list of label names. An issue matches only
    when it has all listed labels. When `labels` is empty,
    `GetRepositoryIssues` omits the filter.

    `state` filters issues by state: `StateOpen`, `StateClosed`, or `StateAll`.

    `sort` orders results by creation time, update time, or comment count.
    `direction` orders results ascending or descending.

    `since` filters to issues updated at or after an ISO 8601 timestamp
    (`YYYY-MM-DDTHH:MM:SSZ`). When `since` is empty, `GetRepositoryIssues`
    omits the filter. For an invalid non-empty value, GitHub responds with
    status 422. In that case, `GetRepositoryIssues` fulfills the returned
    promise with a `RequestError` that has `status` 422 and GitHub's response
    in `response_body`.

    `per_page` sets the page size from 1 to 100 (construct with `MakePerPage`).
    When `per_page` is `None`, GitHub uses its default of 30.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      labels,
      state,
      sort,
      direction,
      since,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    labels: String = "",
    state: IssueState = StateOpen,
    sort: IssueSort = SortByCreated,
    direction: SortDirection = SortDescending,
    since: String = "",
    per_page: (PerPage | None) = None
  ): Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
      "{/owner}{/repo}/issues")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      let u: String val = tpl.expand(vars)
      by_url(
        u + _IssueListQueryParams(
          where labels = labels,
          state = state,
          sort = sort,
          direction = direction,
          since = since,
          per_page = per_page),
        creds)
    | let e: ut.URITemplateParseError =>
      Promise[
        (PaginatedList[Issue] | req.RequestError)
      ] .> apply(
        req.RequestError(
          where message' = e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials
  ): Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    Fetches paginated issues from a URL.
    """
    let ic = IssueJSONConverter
    let plc =
      PaginatedListJSONConverter[Issue](ic)
    let p =
      Promise[
        (PaginatedList[Issue] | req.RequestError)]
    let r =
      PaginatedResultReceiver[Issue](creds, p, plc)

    req.LinkedJSONRequester(creds, url, r)
    p

primitive IssueJSONConverter is req.JSONConverter[Issue]
  """
  Converts a JSON object from the issues API into an Issue.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials): Issue ?
  =>
    """
    Builds an Issue from its JSON representation.
    """
    let url = json("url").as_string()?
    let repository_url =
      json("repository_url").as_string()?
    let labels_url =
      json("labels_url").as_string()?
    let comments_url =
      json("comments_url").as_string()?
    let events_url =
      json("events_url").as_string()?
    let html_url = json("html_url").as_string()?

    let number = json("number").as_i64()?
    let title = json("title").as_string()?
    let user =
      UserJSONConverter(json("user"), creds)?
    let state =
      JSONNavUtil.string_or_none(json("state"))?
    let body =
      JSONNavUtil.string_or_none(json("body"))?

    let labels = recover trn Array[Label] end
    for i in json("labels").as_array()?.values() do
      let l =
        LabelJSONConverter(JSONNav(i), creds)?
      labels.push(l)
    end

    let pr_json = json("pull_request")
    let pull_request =
      match pr_json.json()
      | let _: JSONValue =>
        IssuePullRequestJSONConverter(
          pr_json, creds)?
      else
        None
      end

    Issue(
      creds,
      url,
      repository_url,
      labels_url,
      comments_url,
      events_url,
      html_url,
      number,
      title,
      user,
      consume labels,
      state,
      body,
      pull_request)
