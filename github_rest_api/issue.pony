use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type IssueOrError is (Issue | req.RequestError)

primitive StateOpen
  """
  Select open issues, pull requests, or milestones. Use this state to reopen
  an issue, pull request, or milestone, or to create an open milestone.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this state.
    """
    "open"

primitive StateClosed
  """
  Select closed issues, pull requests, or milestones. Use this state to close
  an issue, pull request, or milestone, or to create a closed milestone.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this state.
    """
    "closed"

primitive StateAll
  """
  Include both open and closed issues, pull requests, or milestones.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this state.
    """
    "all"

type IssueState is (StateOpen | StateClosed | StateAll)
  """
  Filters issues, pull requests, or milestones by state.
  """

primitive SortByCreated
  """
  Sort issues, pull requests, or comments by creation time.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "created"

primitive SortByUpdated
  """
  Sort issues, pull requests, or comments by last update time.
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
  Sort in ascending order (oldest or earliest due date first for time-based
  sorts, fewest first for counts, lowest first for completeness).
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort direction.
    """
    "asc"

primitive SortDescending
  """
  Sort in descending order (newest or latest due date first for time-based
  sorts, most first for counts, highest first for completeness).
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort direction.
    """
    "desc"

type SortDirection is (SortAscending | SortDescending)
  """
  Sets the sort direction for issues, pull requests, comments, milestones,
  workflow run artifacts or Actions caches.
  """

class val Issue
  """
  A GitHub issue. You can update it, create or list its comments, and change
  its labels and assignees. Use `get_parent_issue` to fetch its parent or
  `get_sub_issues` to list its direct children. Use `get_blockers` to list
  the issues that block this issue. Use `get_blocked_issues` to list the
  issues that this issue blocks.

  Use `number` to look up the issue in its repository. To add this issue
  as a sub-issue, use `id` as the value of `sub_issue_id`.

  The `assignees` array lists the users GitHub returned. An empty array means
  no assignments. `None` means the response omitted the list or set it to
  `null`.

  The `pull_request` field is present when the issue
  is a pull request. Each item in `labels` is a repository label: calling
  `update` or `delete` on it edits or permanently deletes the label across
  the entire repository, not just on this issue.

  If you construct an issue or convert JSON yourself, use trusted values for
  `url`, `comments_url`, `events_url`, `repository_url`, `labels_url` and each
  item's `url` in `labels`. If your credentials include a token, `update` sends
  it to `url`, `get_comments` or `create_comment` sends it to `comments_url`,
  and `get_labels`, `add_labels`, `set_labels`, `remove_label` or
  `remove_all_labels` sends it to a URL from `labels_url`. Both `add_labels` and
  `set_labels` send label names there even without a token. Calling `update` or
  `delete` on an item in `labels` sends that token to that label's `url`. Both
  `add_assignees` and `remove_assignees` send logins and any token to a URL that
  starts with `repository_url`.
  The `lock` and `unlock` methods send any token to
  `<repository_url>/issues/<number>/lock`. The `lock` method also
  sends any reason you supply.

  The `get_events` method sends any token to `events_url`. If you request
  another page, the request sends the token to the corresponding `Link`
  target. Users and any issue in an event retain the credentials.

  The `get_field_values` method sends any token to
  `<repository_url>/issues/<number>/issue-field-values`.
  The `update_field_value` method sends the field ID, value and any
  token to the same URL.
  The `delete_field_value` method appends `/<field_id>` to that URL
  and sends any token there.
  The `get_parent_issue` method sends any token to
  `<repository_url>/issues/<number>/parent`.
  The `get_blockers` method sends any token to
  `<repository_url>/issues/<number>/dependencies/blocked_by`.
  The `add_blocker` method sends the blocker ID and any token to that URL.
  The `remove_blocker` method appends `/<blocker_id>` to that URL and
  sends any token there.
  The `get_blocked_issues` method sends any token to
  `<repository_url>/issues/<number>/dependencies/blocking`.
  The `get_sub_issues` method sends any token to
  `<repository_url>/issues/<number>/sub_issues`.
  The `add_sub_issue` method sends the child ID, `replace_parent` and any
  token to that same URL. The `remove_sub_issue` method sends the child ID
  and any token to `<repository_url>/issues/<number>/sub_issue`.
  The `reprioritize_sub_issue` method sends the child ID, position and any
  token to `<repository_url>/issues/<number>/sub_issues/priority`.
  """
  let _creds: req.Credentials
  let id: I64
  let number: I64
  let title: String
  let user: User
  let labels: Array[Label] val
  let assignees: (Array[User] val | None)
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
    id': I64,
    number': I64,
    title': String,
    user': User,
    labels': Array[Label] val,
    state': (String | None),
    body': (String | None),
    pull_request': (IssuePullRequest | None) = None,
    assignees': (Array[User] val | None) = None)
  =>
    """
    Pass the numeric issue ID in `id'` and the issue number within the
    repository in `number'`. Use named arguments to avoid swapping these
    two `I64` values.
    """
    _creds = creds
    url = url'
    repository_url = repository_url'
    labels_url = labels_url'
    comments_url = comments_url'
    events_url = events_url'
    html_url = html_url'
    id = id'
    number = number'
    title = title'
    user = user'
    labels = labels'
    state = state'
    body = body'
    pull_request = pull_request'
    assignees = assignees'

  fun update(
    new_title: (String | None) = None,
    new_body: (String | None) = None,
    new_state: (StateOpen | StateClosed | None) = None,
    new_labels: (Array[String] val | None) = None,
    new_assignees: (Array[String] val | None) = None,
    new_issue_type: (String | None) = None,
    new_milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    """
    On success, GitHub updates the issue and the promise resolves to a
    new `Issue`. The original `Issue` object stays unchanged. This method
    can also edit a pull request. To skip pull requests, check
    `issue.pull_request is None` before updating.

    Each supplied array replaces all labels or assignees. An empty array
    clears that set. See `UpdateIssue` for the other fields and permissions.
    """
    UpdateIssue.by_url(
      url,
      _creds,
      new_title,
      new_body,
      new_state,
      new_labels,
      new_assignees,
      new_issue_type,
      new_milestone)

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

  fun get_events(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    """
    List events at `events_url` with this issue's credentials. Use a
    trusted URL. A query or fragment gives `InvalidURL`. See
    `GetIssueEvents` for pagination and access.
    """
    GetIssueEvents._get(events_url, _creds, per_page)

  fun get_field_values(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
  =>
    """
    List the values assigned to this issue's fields. Use a trusted
    `repository_url` and `number`. A query or fragment in `repository_url`
    gives `InvalidURL`. This method sends any token to the repository.
    Page requests send the token to the corresponding `Link` targets.
    See `GetIssueFieldValues` for pagination and conversion limits.
    """
    GetIssueFieldValues._get(
      _RepositoryURL.from_repository(repository_url), number, _creds, per_page)

  fun update_field_value(field_id: I64, value: IssueFieldInput)
    : Promise[IssueFieldValuesOrError]
  =>
    """
    Set one field on this issue. Use a trusted `repository_url` and
    `number`. This sends the field ID, value and any token to the
    repository. A query or fragment in `repository_url` gives `InvalidURL`.
    See `UpdateIssueFieldValue` for permissions and retry guidance.
    """
    UpdateIssueFieldValue._send(
      _RepositoryURL.from_repository(repository_url),
      number,
      field_id,
      value,
      _creds)

  fun delete_field_value(field_id: I64): Promise[req.DeletedOrError] =>
    """
    Clear one field on this issue. Supply `IssueFieldValue.issue_field_id`.
    Use a trusted `repository_url` and `number`. This sends the field ID
    and any token to the repository. A query or fragment in `repository_url`
    gives `InvalidURL`. See `DeleteIssueFieldValue` for access requirements,
    response codes and retry guidance.
    """
    DeleteIssueFieldValue._delete(
      _RepositoryURL.from_repository(repository_url), number, field_id, _creds)

  fun get_parent_issue(): Promise[IssueOrError] =>
    """
    Fetch this issue's parent. Use a trusted `repository_url` and `number`.
    A query or fragment in `repository_url` gives `InvalidURL`.
    The request sends any token to the repository. The returned parent
    retains the credentials. See `GetParentIssue` for access and errors.
    """
    GetParentIssue._get(
      _RepositoryURL.from_repository(repository_url), number, _creds)

  fun get_blockers(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    List issues that block this issue. Use a trusted `repository_url`
    and `number`.
    A query or fragment in `repository_url` gives `InvalidURL`.
    The request sends any token to the repository. Page requests send
    the token to the corresponding `Link` targets. Each returned issue
    retains the credentials. See `GetIssueBlockers` for details.
    """
    GetIssueBlockers._get(
      _RepositoryURL.from_repository(repository_url), number, _creds, per_page)

  fun add_blocker(blocker_id: I64): Promise[IssueOrError] =>
    """
    Add a blocker by its `id`.
    Use a trusted `repository_url` and `number`. A query or fragment in
    `repository_url` gives `InvalidURL`. This method sends the blocker ID
    and any token to the repository. See `AddIssueBlocker` for permissions
    and retry guidance.
    """
    _IssueBlockerWrite(
      _RepositoryURL.from_repository(repository_url),
      number,
      blocker_id,
      _creds,
      AddIssueBlocker)

  fun remove_blocker(blocker_id: I64): Promise[IssueOrError] =>
    """
    Remove a blocker by its `id`. Both issues remain.
    Use a trusted `repository_url` and `number`. A query or fragment in
    `repository_url` gives `InvalidURL`. This method sends the blocker ID
    and any token to the repository. See `RemoveIssueBlocker` for permissions
    and retry guidance.
    """
    _IssueBlockerWrite(
      _RepositoryURL.from_repository(repository_url),
      number,
      blocker_id,
      _creds,
      RemoveIssueBlocker)

  fun get_blocked_issues(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    List issues that this issue blocks. Use a trusted `repository_url`
    and `number`.
    A query or fragment in `repository_url` gives `InvalidURL`.
    The request sends any token to the repository. Page requests send
    the token to the corresponding `Link` targets. Each returned issue
    retains the credentials. See `GetBlockedIssues` for details.
    """
    GetBlockedIssues._get(
      _RepositoryURL.from_repository(repository_url), number, _creds, per_page)

  fun get_sub_issues(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    List direct sub-issues. Use a trusted `repository_url` and `number`.
    A query or fragment in `repository_url` gives `InvalidURL`.
    The request sends any token to the repository. Page requests send
    the token to the corresponding `Link` targets. Each returned issue
    retains the credentials. See `GetSubIssues` for pagination and access.
    """
    GetSubIssues._get(
      _RepositoryURL.from_repository(repository_url), number, _creds, per_page)

  fun add_sub_issue(sub_issue_id: I64, replace_parent: Bool = false)
    : Promise[IssueOrError]
  =>
    """
    Add a child by its `id`. Set `replace_parent` to true only to move it
    from another parent. Use a trusted `repository_url` and `number`.
    A query or fragment in `repository_url` gives `InvalidURL`.
    This method sends the child ID, replacement flag and any token to the
    repository. See `AddSubIssue` for permissions and retry guidance.
    """
    _SubIssueWrite(
      _RepositoryURL.from_repository(repository_url),
      number,
      sub_issue_id,
      _creds,
      AddSubIssue,
      replace_parent)

  fun remove_sub_issue(sub_issue_id: I64): Promise[IssueOrError] =>
    """
    Detach a child by its `id`. Both issues remain. Use a trusted
    `repository_url` and `number`. A query or fragment in `repository_url`
    gives `InvalidURL`. This method sends the child ID and any token to
    the repository. See `RemoveSubIssue` for permissions and retry guidance.
    """
    _SubIssueWrite(
      _RepositoryURL.from_repository(repository_url),
      number,
      sub_issue_id,
      _creds,
      RemoveSubIssue)

  fun reprioritize_sub_issue(sub_issue_id: I64, position: SubIssuePosition)
    : Promise[IssueOrError]
  =>
    """
    Move a child by its `id`. Pass `BeforeSubIssue(sibling.id)` or
    `AfterSubIssue(sibling.id)` to place it relative to another child.
    Use a trusted `repository_url` and `number`. A query or fragment in
    `repository_url` gives `InvalidURL`. This method sends both IDs, the
    direction and any token to the repository. See `ReprioritizeSubIssue`
    for permissions and retry guidance.
    """
    ReprioritizeSubIssue._send(
      _RepositoryURL.from_repository(repository_url),
      number,
      sub_issue_id,
      position,
      _creds)

  fun lock(reason: (IssueLockReason | None) = None)
    : Promise[req.DeletedOrError]
  =>
    """
    Lock this conversation. Use a trusted `repository_url` and `number`.
    The request sends the reason and any token to the repository.
    See `LockIssue` for permissions and results.
    """
    _IssueLockWrite(
      _RepositoryURL.from_repository(repository_url), number, reason, _creds)

  fun unlock(): Promise[req.DeletedOrError] =>
    """
    Unlock this conversation. Use a trusted `repository_url` and `number`.
    The request sends any token to the repository.
    See `UnlockIssue` for permissions and results.
    """
    _IssueLockWrite(
      _RepositoryURL.from_repository(repository_url),
      number,
      UnlockIssue,
      _creds)

  fun add_assignees(logins: Array[String] val): Promise[IssueOrError] =>
    """
    Assign users to an issue or pull request. Other assignments
    stay in place. Use a trusted `repository_url`. This method sends the
    logins and any token there. Check `assignees` on the new `Issue`.
    See `AddIssueAssignees` for permissions and limits.
    """
    _IssueAssigneeWrite(
      _RepositoryURL.from_repository(repository_url),
      number,
      AddIssueAssignees,
      logins,
      _creds)

  fun remove_assignees(logins: Array[String] val): Promise[IssueOrError] =>
    """
    Remove users from an issue or pull request. Other assignments
    stay in place. Use a trusted `repository_url`. This method sends the
    logins and any token there. Check `assignees` on the new `Issue`.
    See `RemoveIssueAssignees` for permissions and limits.
    """
    _IssueAssigneeWrite(
      _RepositoryURL.from_repository(repository_url),
      number,
      RemoveIssueAssignees,
      logins,
      _creds)

  fun get_labels(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    """
    Lists the labels on this issue as a paginated list. Use this method to
    refresh labels from GitHub or to page with `MakePerPage` (GitHub
    defaults to 30 when `per_page` is `None`); call `next_page()` to fetch
    the next page. Each returned `Label` is a repository label: calling
    `update` or `delete` on it edits or permanently deletes the label across
    the entire repository, not just on this issue. If you construct an issue
    or convert JSON yourself, use a trusted `labels_url`. If your credentials
    include a token, `get_labels` sends it there.
    """
    match \exhaustive\ ut.URITemplateParse(labels_url)
    | let tpl: ut.URITemplate =>
      _ListLabels(tpl.expand(ut.URITemplateVariables), _creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Label] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun add_labels(names: Array[String] val): Promise[IssueLabelsOrError] =>
    """
    Adds one or more labels by name and keeps the existing assignments.
    The original `Issue` object keeps its previous `labels` array. Check
    GitHub before retrying a failed request.
    """
    AddIssueLabels._send(
      _IssueLabelTarget.collection(labels_url), names, _creds)

  fun set_labels(names: Array[String] val): Promise[IssueLabelsOrError] =>
    """
    Replaces all label assignments on this issue. Omitted labels lose their
    assignment. Use `remove_all_labels` to clear the set explicitly.
    Check GitHub before retrying to avoid overwriting later changes.
    """
    SetIssueLabels._send(
      _IssueLabelTarget.collection(labels_url), names, _creds)

  fun remove_label(name: String): Promise[IssueLabelsOrError] =>
    """
    Detaches one label from this issue and returns the remaining labels.
    The repository label stays intact. Check GitHub before retrying.

    Use a trusted `repository_url`. The `labels_url` must equal that URL
    followed by `/issues/<number>/labels{/name}` with this issue's number
    and no query, fragment or other variables.
    An invalid template or an empty, `.` or `..` name causes `InvalidURL`.
    """
    RemoveIssueLabel._send(
      _IssueLabelTarget.single(labels_url, repository_url, number, name),
      _creds)

  fun remove_all_labels(): Promise[req.DeletedOrError] =>
    """
    Removes every label from this issue. This method also removes labels from
    a pull request; check `issue.pull_request is None` first to skip pull
    requests. If you construct an issue or convert JSON yourself, use a
    trusted `labels_url`. If your credentials include a token,
    `remove_all_labels` sends it there.
    """
    match \exhaustive\ ut.URITemplateParse(labels_url)
    | let tpl: ut.URITemplate =>
      RemoveAllIssueLabels.by_url(tpl.expand(ut.URITemplateVariables), _creds)
    | let e: ut.URITemplateParseError =>
      Promise[req.DeletedOrError] .> apply(req.InvalidURL(e.message))
    end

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
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials): Promise[IssueOrError]
  =>
    """
    Fetches an issue from a URL.
    """
    let p = Promise[IssueOrError]
    let receiver = req.ResultReceiver[Issue](p, IssueJSONConverter)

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

primitive GetParentIssue
  """
  Fetch the parent of a sub-issue. Public data needs no token.
  A fine-grained token needs read access to Issues.
  """
  fun apply(owner: String, repo: String, number: I64, creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    """
    Pass the sub-issue number. An empty string, `.` or `..` for `owner`
    or `repo` gives `InvalidURL`. The parent can belong to a different
    repository and retains the credentials.

    GitHub can return 404 if the issue has no parent or if the issue
    itself is missing. Both cases give `UnexpectedStatus` with the
    response body. A null `user` or a string in `labels` on the parent
    gives `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), number, creds)

  fun _get(
    repository_url: (String | req.InvalidURL),
    number: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      GetIssue.by_url(url + "/issues/" + number.string() + "/parent", creds)
    | let e: req.InvalidURL => Promise[IssueOrError] .> apply(e)
    end

primitive GetIssueBlockers
  """
  List issues that block an issue. Public data needs no token.
  A fine-grained token needs read access to Issues.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    Pass the blocked issue number. An empty string, `.` or `..` for
    `owner` or `repo` gives `InvalidURL`. Use `MakePerPage` to set the
    page size and `next_page` to fetch more blockers.

    A blocker can belong to another repository. Use its own
    `repository_url` and `number` to identify it. Each returned issue
    retains the credentials. If conversion fails for any blocker,
    the promise resolves to `ConversionFailed` for the whole page.
    A null `user` or a string in `labels` causes this error.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), number, creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String =
        url + "/issues/" + number.string() + "/dependencies/blocked_by"
      _GetPaginatedList[Issue](target, IssueJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Issue] | req.RequestError)] .> apply(e)
    end

primitive GetBlockedIssues
  """
  List the issues that the supplied issue blocks. To list the issues that
  block it, use `GetIssueBlockers` instead. Public data needs no token.
  A fine-grained token needs read access to Issues.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    Pass the blocking issue number. An empty string, `.` or `..` for
    `owner` or `repo` gives `InvalidURL`. Use `MakePerPage` to set the
    page size and `next_page` to fetch more issues.

    A blocked issue can belong to another repository. Use its own
    `repository_url` and `number` to identify it. Each returned issue
    retains the credentials. If conversion fails for any issue,
    the promise resolves to `ConversionFailed` for the whole page.
    A null `user` or a string in `labels` causes this error.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), number, creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String =
        url + "/issues/" + number.string() + "/dependencies/blocking"
      _GetPaginatedList[Issue](target, IssueJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Issue] | req.RequestError)] .> apply(e)
    end

primitive GetSubIssues
  """
  List the direct sub-issues of an issue. Public data needs no token.
  A fine-grained token needs read access to Issues.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    Pass the parent issue number. An empty string, `.` or `..` for
    `owner` or `repo` gives `InvalidURL`. Use `MakePerPage` to set the
    page size and `next_page` to fetch more sub-issues.

    A sub-issue can belong to another repository. Use its own
    `repository_url` and `number` to identify it. Each returned issue
    retains the credentials. If conversion fails for any sub-issue,
    the promise resolves to `ConversionFailed` for the whole page.
    A null `user` or a string in `labels` causes this error.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), number, creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String = url + "/issues/" + number.string() + "/sub_issues"
      _GetPaginatedList[Issue](target, IssueJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Issue] | req.RequestError)] .> apply(e)
    end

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
    promise with an `UnexpectedStatus` error whose `status()` is 422 and whose
    `response_body()` returns GitHub's response.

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
        req.InvalidURL(e.message))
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
    let r = PaginatedResultReceiver[Issue](p, plc)

    req.LinkedJSONRequester(creds, url, r)
    p

primitive IssueJSONConverter is req.JSONConverter[Issue]
  """
  Converts a JSON object from the issues API into an Issue.

  Use trusted JSON when supplying credentials with a token. Calling `update`,
  `get_comments`, `create_comment`, `get_labels`, `add_labels`, `set_labels`,
  `remove_label` or `remove_all_labels` on the returned `Issue`, or `update`
  or `delete` on any item in `labels`, sends that token to the corresponding
  parsed URL. The assignee methods send logins and any token to a URL
  based on `repository_url`. The `lock` and `unlock` methods send any
  token to `<repository_url>/issues/<number>/lock`. The `lock` method
  also sends any reason you supply.

  The `get_events` method sends any token to `events_url`. If you request
  another page, the request sends the token to the corresponding `Link`
  target. Users and any issue in an event retain the credentials.

  The `get_field_values` method sends any token to
  `<repository_url>/issues/<number>/issue-field-values`.
  The `update_field_value` method sends the field ID, value and any
  token to the same URL.
  The `delete_field_value` method appends `/<field_id>` to that URL
  and sends any token there.
  The `get_parent_issue` method sends any token to
  `<repository_url>/issues/<number>/parent`.
  The `get_blockers` method sends any token to
  `<repository_url>/issues/<number>/dependencies/blocked_by`.
  The `add_blocker` method sends the blocker ID and any token to that URL.
  The `remove_blocker` method appends `/<blocker_id>` to that URL and
  sends any token there.
  The `get_blocked_issues` method sends any token to
  `<repository_url>/issues/<number>/dependencies/blocking`.
  The `get_sub_issues` method sends any token to
  `<repository_url>/issues/<number>/sub_issues`.
  The `add_sub_issue` method sends the child ID, `replace_parent` and any
  token to that same URL. The `remove_sub_issue` method sends the child ID
  and any token to `<repository_url>/issues/<number>/sub_issue`.
  The `reprioritize_sub_issue` method sends the child ID, position and any
  token to `<repository_url>/issues/<number>/sub_issues/priority`.
  A non-null `assignees` field must be an array of users. A malformed field
  or user fails conversion of the issue and any page that contains it.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials): Issue ?
  =>
    """
    Builds an issue from JSON. Both `id` and `number` must be integers.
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

    let id = json("id").as_i64()?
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

    let assigned = json("assignees")
    let assignees: (Array[User] val | None) =
      if _JSONAbsentOrNull(assigned) then
        None
      else
        let users = recover trn Array[User] end
        for item in assigned.as_array()?.values() do
          users.push(UserJSONConverter(JSONNav(item), creds)?)
        end
        consume users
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
      id,
      number,
      title,
      user,
      consume labels,
      state,
      body,
      pull_request,
      assignees)
