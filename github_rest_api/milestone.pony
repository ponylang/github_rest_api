use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type MilestoneOrError is (Milestone | req.RequestError)
  """
  The result of an operation that fetches, creates, or updates a `Milestone`.
  """

type MilestoneState is (StateOpen | StateClosed | StateAll)
  """
  Filters milestones by state: open, closed, or all.
  """

primitive SortByDueOn
  """
  Sort milestones by due date.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "due_on"

primitive SortByCompleteness
  """
  Sort milestones by completion percentage.
  """
  fun query_value(): String val =>
    """
    Returns the query parameter value for this sort option.
    """
    "completeness"

type MilestoneSort is (SortByDueOn | SortByCompleteness)
  """
  Controls how GitHub orders a repository's milestones.
  """

class val Milestone
  """
  A GitHub repository milestone. You can update it, delete it, and list the
  labels on its issues.

  `description`, `closed_at`, and `due_on` are `None` when the response omits
  the field or its value is null. A null `creator` in an API response causes
  `ConversionFailed`. Each item returned by `get_labels` is a repository
  label: calling `update` or `delete` on it edits or permanently deletes the
  label across the entire repository, not just on this milestone.

  If you construct a milestone or convert JSON yourself, use trusted values
  for `url` and `labels_url`. If your credentials include a token, `update`
  and `delete` send that token to `url`, and `get_labels` sends it to
  `labels_url`.
  """
  let _creds: req.Credentials
  let id: I64
  let node_id: String
  let number: I64
  let title: String
  let description: (String | None)
  let state: String
  let creator: User
  let open_issues: I64
  let closed_issues: I64
  let url: String
  let html_url: String
  let labels_url: String
  let created_at: String
  let updated_at: String
  let closed_at: (String | None)
  let due_on: (String | None)

  new val create(
    creds: req.Credentials,
    id': I64,
    node_id': String,
    number': I64,
    title': String,
    description': (String | None),
    state': String,
    creator': User,
    open_issues': I64,
    closed_issues': I64,
    url': String,
    html_url': String,
    labels_url': String,
    created_at': String,
    updated_at': String,
    closed_at': (String | None),
    due_on': (String | None))
  =>
    """
    Creates a `Milestone`. Pass trusted `url'` and `labels_url'` values; if
    `creds` includes a token, `update` and `delete` send that token to `url'`,
    and `get_labels` sends it to `labels_url'`.
    """
    _creds = creds
    id = id'
    node_id = node_id'
    number = number'
    title = title'
    description = description'
    state = state'
    creator = creator'
    open_issues = open_issues'
    closed_issues = closed_issues'
    url = url'
    html_url = html_url'
    labels_url = labels_url'
    created_at = created_at'
    updated_at = updated_at'
    closed_at = closed_at'
    due_on = due_on'

  fun update(
    new_title: (String | None) = None,
    new_state: (StateOpen | StateClosed | None) = None,
    new_description: (String | None) = None,
    new_due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    """
    Updates this milestone at `url`. On success, the returned promise resolves
    to a new `Milestone`, and this `Milestone` stays unchanged. Passing `None`
    omits a field so GitHub keeps its current value; omitting all fields sends
    `{}`. Passing `""` for `new_description` sends `""`. Pass `new_due_on` as
    an ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`); you can set `due_on`, but
    you cannot clear it through this API.

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write. A null
    `creator` in the response causes `ConversionFailed`.
    """
    UpdateMilestone._by_url(
      url, _creds, new_title, new_state, new_description, new_due_on)

  fun delete(): Promise[req.DeletedOrError] =>
    """
    Permanently deletes this milestone at `url`. The returned promise resolves
    to `Deleted` on HTTP 204.
    """
    DeleteMilestone._by_url(url, _creds)

  fun get_labels(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    """
    Lists labels for every issue in this milestone at `labels_url` as a
    paginated list. Use `MakePerPage` to set the page size (GitHub defaults to
    30 when `per_page` is `None`) and `next_page()` to fetch the next page.

    Each returned `Label` is a repository label: calling `update` or `delete`
    on it edits or permanently deletes the label across the entire repository,
    not just on this milestone.
    """
    _ListLabels(labels_url, _creds, per_page)

primitive MilestoneJSONConverter is req.JSONConverter[Milestone]
  """
  Converts a JSON object from the milestones API into a `Milestone`.

  `description`, `closed_at`, and `due_on` become `None` when omitted or null.
  A missing or null `creator` fails conversion. Use trusted JSON when
  supplying credentials with a token: calling `update` or `delete` on the
  returned `Milestone` sends that token to its parsed `url`, and calling
  `get_labels` sends it to `labels_url`.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Milestone ? =>
    """
    Parses a milestone JSON object into a `Milestone`, raising an error if a
    required field is missing or null, or if any present field has an
    unexpected type.
    """
    let id = json("id").as_i64()?
    let node_id = json("node_id").as_string()?
    let number = json("number").as_i64()?
    let title = json("title").as_string()?
    let description = _optional_string(json("description"))?
    let state = json("state").as_string()?
    let creator = UserJSONConverter(json("creator"), creds)?
    let open_issues = json("open_issues").as_i64()?
    let closed_issues = json("closed_issues").as_i64()?
    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let labels_url = json("labels_url").as_string()?
    let created_at = json("created_at").as_string()?
    let updated_at = json("updated_at").as_string()?
    let closed_at = _optional_string(json("closed_at"))?
    let due_on = _optional_string(json("due_on"))?
    Milestone(
      creds,
      id,
      node_id,
      number,
      title,
      description,
      state,
      creator,
      open_issues,
      closed_issues,
      url,
      html_url,
      labels_url,
      created_at,
      updated_at,
      closed_at,
      due_on)

  fun _optional_string(nav: JSONNav): (String | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_string()? end

primitive GetRepositoryMilestones
  """
  Lists milestones in a repository as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    state: MilestoneState = StateOpen,
    sort: MilestoneSort = SortByDueOn,
    direction: SortDirection = SortAscending,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Milestone] | req.RequestError)]
  =>
    """
    Lists open milestones in `owner`/`repo` by default, sorted by due date in
    ascending order. Use `StateClosed` or `StateAll` to change the state
    filter, `SortByCompleteness` to sort by completion percentage, and
    `SortDescending` to reverse the sort order. Use `MakePerPage` to set the
    page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page.

    Passing `""`, `"."`, or `".."` for `owner` or `repo` resolves the returned
    promise to `InvalidURL` without opening a connection. A null `creator` on
    any milestone on the page causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      state,
      sort,
      direction,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    state: MilestoneState = StateOpen,
    sort: MilestoneSort = SortByDueOn,
    direction: SortDirection = SortAscending,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Milestone] | req.RequestError)]
  =>
    match \exhaustive\ _MilestoneURL.list_url(base_url, owner, repo)
    | let u: String => _list(u, creds, state, sort, direction, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Milestone] | req.RequestError)] .> apply(e)
    end

  fun _list(
    url: String,
    creds: req.Credentials,
    state: MilestoneState,
    sort: MilestoneSort,
    direction: SortDirection,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Milestone] | req.RequestError)]
  =>
    let query = _MilestoneListQueryParams(state, sort, direction, per_page)
    _GetPaginatedList[Milestone](url + query, MilestoneJSONConverter, creds)

primitive GetMilestone
  """
  Fetches a single milestone in a repository by number.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[MilestoneOrError]
  =>
    """
    Fetches milestone `number` in `owner`/`repo`. Passing `""`, `"."`, or
    `".."` for `owner` or `repo` resolves the returned promise to `InvalidURL`
    without opening a connection. A null `creator` in the response causes
    `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[MilestoneOrError]
  =>
    match \exhaustive\ _MilestoneURL.item_url(base_url, owner, repo, number)
    | let u: String => _by_url(u, creds)
    | let e: req.InvalidURL => Promise[MilestoneOrError] .> apply(e)
    end

  fun _by_url(url: String, creds: req.Credentials): Promise[MilestoneOrError] =>
    let p = Promise[MilestoneOrError]
    let r = req.ResultReceiver[Milestone](p, MilestoneJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

primitive CreateMilestone
  """
  Creates a milestone in a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    title: String,
    creds: req.Credentials,
    state: (StateOpen | StateClosed | None) = None,
    description: (String | None) = None,
    due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    """
    Creates a milestone with `title` in `owner`/`repo`. Passing `None` omits
    optional fields (GitHub defaults `state` to `"open"`). Pass `due_on` as an
    ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`). Passing `""`, `"."`, or
    `".."` for `owner` or `repo` resolves the returned promise to `InvalidURL`
    without opening a connection.

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write. A null
    `creator` in the response causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      title,
      creds,
      state,
      description,
      due_on)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    title: String,
    creds: req.Credentials,
    state: (StateOpen | StateClosed | None) = None,
    description: (String | None) = None,
    due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    match \exhaustive\ _MilestoneURL.list_url(base_url, owner, repo)
    | let u: String => _by_url(u, title, creds, state, description, due_on)
    | let e: req.InvalidURL => Promise[MilestoneOrError] .> apply(e)
    end

  fun _by_url(
    url: String,
    title: String,
    creds: req.Credentials,
    state: (StateOpen | StateClosed | None) = None,
    description: (String | None) = None,
    due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    let p = Promise[MilestoneOrError]
    let r = req.ResultReceiver[Milestone](p, MilestoneJSONConverter)
    let json = _MilestoneWriteBody(title, state, description, due_on)
    req.JSONRequester.post(creds, url, json, r)
    p

primitive UpdateMilestone
  """
  Updates an existing milestone in a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    title: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    description: (String | None) = None,
    due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    """
    Updates milestone `number` in `owner`/`repo`. Passing `None` omits a field
    so GitHub keeps its current value; omitting all fields sends `{}`. Passing
    `""` for `description` sends `""`. Pass `due_on` as an ISO 8601 timestamp
    (`YYYY-MM-DDTHH:MM:SSZ`); you can set `due_on`, but you cannot clear it
    through this API. Passing `""`, `"."`, or `".."` for `owner` or `repo`
    resolves the returned promise to `InvalidURL` without opening a
    connection.

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write. A null
    `creator` in the response causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      creds,
      title,
      state,
      description,
      due_on)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    title: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    description: (String | None) = None,
    due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    match \exhaustive\ _MilestoneURL.item_url(base_url, owner, repo, number)
    | let u: String => _by_url(u, creds, title, state, description, due_on)
    | let e: req.InvalidURL => Promise[MilestoneOrError] .> apply(e)
    end

  fun _by_url(
    url: String,
    creds: req.Credentials,
    title: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    description: (String | None) = None,
    due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    let p = Promise[MilestoneOrError]
    let r = req.ResultReceiver[Milestone](p, MilestoneJSONConverter)
    let json = _MilestoneWriteBody(title, state, description, due_on)
    req.JSONRequester.patch(creds, url, json, r)
    p

primitive DeleteMilestone
  """
  Deletes a milestone from a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Permanently deletes milestone `number` from `owner`/`repo`. The returned
    promise resolves to `Deleted` on HTTP 204. Passing `""`, `"."`, or `".."`
    for `owner` or `repo` resolves the returned promise to `InvalidURL`
    without opening a connection.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    match \exhaustive\ _MilestoneURL.item_url(base_url, owner, repo, number)
    | let u: String => _by_url(u, creds)
    | let e: req.InvalidURL => Promise[req.DeletedOrError] .> apply(e)
    end

  fun _by_url(url: String, creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    req.NoContentRequester.delete(creds, url, req.DeletedResultReceiver(p))
    p

primitive GetMilestoneLabels
  """
  Lists labels for every issue in a milestone as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    """
    Lists labels for every issue in milestone `number` in `owner`/`repo`. Use
    `MakePerPage` to set the page size (GitHub defaults to 30 when `per_page`
    is `None`) and `next_page()` to fetch the next page. Passing `""`, `"."`,
    or `".."` for `owner` or `repo` resolves the returned promise to
    `InvalidURL` without opening a connection.

    Each returned `Label` is a repository label: calling `update` or `delete`
    on it edits or permanently deletes the label across the entire repository,
    not just on that milestone.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    match \exhaustive\ _MilestoneURL.labels_url(base_url, owner, repo, number)
    | let u: String => _ListLabels(u, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Label] | req.RequestError)] .> apply(e)
    end

primitive _MilestoneURL
  fun list_url(
    base_url: String,
    owner: String,
    repo: String)
    : (String | req.InvalidURL)
  =>
    _expand(base_url + "/repos{/owner}{/repo}/milestones", owner, repo)

  fun item_url(
    base_url: String,
    owner: String,
    repo: String,
    number: I64)
    : (String | req.InvalidURL)
  =>
    _expand(
      base_url + "/repos{/owner}{/repo}/milestones{/number}",
      owner,
      repo,
      number)

  fun labels_url(
    base_url: String,
    owner: String,
    repo: String,
    number: I64)
    : (String | req.InvalidURL)
  =>
    _expand(
      base_url + "/repos{/owner}{/repo}/milestones{/number}/labels",
      owner,
      repo,
      number)

  fun _expand(
    template: String,
    owner: String,
    repo: String,
    number: (I64 | None) = None)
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
      tpl.expand(vars)
    | let e: ut.URITemplateParseError =>
      req.InvalidURL(e.message)
    end

  fun expand_template(template_url: String, number: I64)
    : (String | req.InvalidURL)
  =>
    _ExpandTemplateSegment(
      template_url,
      "number",
      "Milestone",
      number.string(),
      "Repository milestones_url template does not accept a milestone number")

primitive _MilestoneListQueryParams
  fun apply(
    state: MilestoneState,
    sort: MilestoneSort,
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
        match \exhaustive\ per_page
        | let n: PerPage => p.push(("per_page", n().string()))
        | None => None
        end
        p
      end
    req.QueryParams(params)

primitive _MilestoneWriteBody
  fun apply(
    title: (String | None),
    state: (StateOpen | StateClosed | None),
    description: (String | None),
    due_on: (String | None))
    : String val
  =>
    var obj = JSONObject
    match \exhaustive\ title
    | let t: String => obj = obj.update("title", t)
    | None => None
    end
    match \exhaustive\ state
    | let s: (StateOpen | StateClosed) =>
      obj = obj.update("state", s.query_value())
    | None => None
    end
    match \exhaustive\ description
    | let d: String => obj = obj.update("description", d)
    | None => None
    end
    match \exhaustive\ due_on
    | let due: String => obj = obj.update("due_on", due)
    | None => None
    end
    obj.print()
