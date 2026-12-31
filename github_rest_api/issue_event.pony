use "json"
use "promises"
use req = "request"

class val IssueEventLabel
  """
  A label at the time of an event. GitHub omits the label ID.
  """
  let name: String
  let color: String

  new val create(name': String, color': String) =>
    """
    Supply the label name and color from the event.
    """
    name = name'
    color = color'

class val IssueEventRename
  """
  The titles before and after a rename.
  """
  let previous_title: String
  let new_title: String

  new val create(previous_title': String, new_title': String) =>
    """
    Supply the original title first.
    """
    previous_title = previous_title'
    new_title = new_title'

class val IssueEvent
  """
  An event on an issue or pull request. `id` identifies the event.
  `event` is the name GitHub sends, such as `labeled` or `closed`.
  `user` is the account that performed the action (the `actor` in JSON).

  The commit ID and URL can be `None`. The change details describe
  label, assignment, milestone and title changes. They are `None` when
  absent or null. Other details, such as project changes, are omitted.

  Repository events can include the affected `issue`. It is `None` if
  GitHub omits the issue or returns null, as when you list events for
  one issue. The issue retains the credentials for subsequent requests.
  The issue can reflect later changes. Use the event details for historical
  values. For example, a label added by this event can be absent from
  `issue.labels` if someone has since removed it.
  """
  let id: I64
  let node_id: String
  let url: String
  let event: String
  let created_at: String
  let user: User
  let commit_id: (String | None)
  let commit_url: (String | None)
  let label: (IssueEventLabel | None)
  let assignee: (User | None)
  let assigner: (User | None)
  let milestone_title: (String | None)
  let rename: (IssueEventRename | None)
  let issue: (Issue | None)

  new val create(
    id': I64,
    node_id': String,
    url': String,
    event': String,
    created_at': String,
    user': User,
    commit_id': (String | None),
    commit_url': (String | None),
    label': (IssueEventLabel | None) = None,
    assignee': (User | None) = None,
    assigner': (User | None) = None,
    milestone_title': (String | None) = None,
    rename': (IssueEventRename | None) = None,
    issue': (Issue | None) = None)
  =>
    """
    Use the event ID for `id'` and the account that performed the action
    for `user'`. Pass `None` for unavailable commit details.
    """
    id = id'
    node_id = node_id'
    url = url'
    event = event'
    created_at = created_at'
    user = user'
    commit_id = commit_id'
    commit_url = commit_url'
    label = label'
    assignee = assignee'
    assigner = assigner'
    milestone_title = milestone_title'
    rename = rename'
    issue = issue'

primitive IssueEventLabelJSONConverter is req.JSONConverter[IssueEventLabel]
  """
  Convert a label from an issue event.
  """
  fun apply(json: JSONNav, creds: req.Credentials): IssueEventLabel ? =>
    """
    Require a name and color.
    """
    IssueEventLabel(json("name").as_string()?, json("color").as_string()?)

primitive IssueEventRenameJSONConverter is req.JSONConverter[IssueEventRename]
  """
  Convert a title change from an issue event.
  """
  fun apply(json: JSONNav, creds: req.Credentials): IssueEventRename ? =>
    """
    Read the previous title from `from` and the new title from `to`.
    """
    IssueEventRename(json("from").as_string()?, json("to").as_string()?)

primitive IssueEventJSONConverter is req.JSONConverter[IssueEvent]
  """
  Convert an issue event. Use trusted JSON. Each `User` and the optional
  `Issue` retain the supplied credentials. See `IssueJSONConverter` for
  the requests you can make with the issue.
  """
  fun apply(json: JSONNav, creds: req.Credentials): IssueEvent ? =>
    """
    Require an actor and both commit keys, even for null commit values.
    Preserve unfamiliar event names. Convert the change details that
    GitHub supplies regardless of the event name. Skip `issue` when it
    is absent or null. If `IssueJSONConverter` rejects a supplied issue,
    `GetIssueEvents` and `GetRepositoryIssueEvents` return
    `ConversionFailed` for the whole page.
    """
    let label = json("label")
    let assignee = json("assignee")
    let assigner = json("assigner")
    let milestone = json("milestone")
    let rename = json("rename")
    let issue = json("issue")
    IssueEvent(
      json("id").as_i64()?,
      json("node_id").as_string()?,
      json("url").as_string()?,
      json("event").as_string()?,
      json("created_at").as_string()?,
      UserJSONConverter(json("actor"), creds)?,
      JSONNavUtil.string_or_none(json("commit_id"))?,
      JSONNavUtil.string_or_none(json("commit_url"))?,
      if not _JSONAbsentOrNull(label) then
        IssueEventLabelJSONConverter(label, creds)?
      end,
      if not _JSONAbsentOrNull(assignee) then
        UserJSONConverter(assignee, creds)?
      end,
      if not _JSONAbsentOrNull(assigner) then
        UserJSONConverter(assigner, creds)?
      end,
      if not _JSONAbsentOrNull(milestone) then
        milestone("title").as_string()?
      end,
      if not _JSONAbsentOrNull(rename) then
        IssueEventRenameJSONConverter(rename, creds)?
      end,
      if not _JSONAbsentOrNull(issue) then
        IssueJSONConverter(issue, creds)?
      end)

primitive GetIssueEvents
  """
  List events for an issue or pull request. Public data needs no token.
  A fine-grained token needs read access to Issues or Pull requests.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    """
    Pass the issue number. An empty string, `.` or `..` for `owner` or
    `repo` gives `InvalidURL`. Use `MakePerPage` to request a page size.
    Follow `next_page` to read the rest of the history. A malformed
    event causes `ConversionFailed` for the whole page.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      _get(url + "/issues/" + number.string() + "/events", creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[IssueEvent] | req.RequestError)] .> apply(e)
    end

  fun _get(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    if url.contains("?") or url.contains("#") then
      Promise[(PaginatedList[IssueEvent] | req.RequestError)]
        .> apply(req.InvalidURL(
          "Expected an events URL without a query or fragment"))
    else
      _GetPaginatedList[IssueEvent](
        url, IssueEventJSONConverter, creds, per_page)
    end

primitive GetRepositoryIssueEvents
  """
  List events for issues and pull requests in a repository. Public data
  needs no token. A fine-grained token needs read access to Issues.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    """
    Use `MakePerPage` to request a page size. Follow `next_page` to read
    more events. An empty string, `.` or `..` for `owner` or `repo` gives
    `InvalidURL`.

    Check `IssueEvent.issue` for the affected issue or pull request.
    GitHub permits a null actor, but `IssueEvent` requires an account.
    A supplied issue needs an author and label objects. A null
    actor or a malformed event gives `ConversionFailed` for the whole page.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      _GetPaginatedList[IssueEvent](
        url + "/issues/events", IssueEventJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[IssueEvent] | req.RequestError)] .> apply(e)
    end
