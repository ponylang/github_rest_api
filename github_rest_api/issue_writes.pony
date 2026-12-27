use "json"
use "promises"
use req = "request"
use ut = "uri/template"

primitive CreateIssue
  """
  Creates an issue in a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    title: String,
    creds: req.Credentials,
    body: (String | None) = None,
    labels: (Array[String] val | None) = None,
    assignees: (Array[String] val | None) = None,
    issue_type: (String | None) = None,
    milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    """
    Creates an issue with the given title. `None` omits an optional field.
    Use label names, assignee logins, an issue type name, and a milestone
    number. GitHub can silently ignore these fields without push access.
    Check `labels` and `assignees` on the returned `Issue`. If `assignees`
    is `None`, the assignments are unknown. The result omits the type and
    milestone.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      title,
      creds,
      body,
      labels,
      assignees,
      issue_type,
      milestone)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    title: String,
    creds: req.Credentials,
    body: (String | None) = None,
    labels: (Array[String] val | None) = None,
    assignees: (Array[String] val | None) = None,
    issue_type: (String | None) = None,
    milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/issues")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      by_url(
        tpl.expand(vars),
        title,
        creds,
        body,
        labels,
        assignees,
        issue_type,
        milestone)
    | let e: ut.URITemplateParseError =>
      Promise[IssueOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    title: String,
    creds: req.Credentials,
    body: (String | None) = None,
    labels: (Array[String] val | None) = None,
    assignees: (Array[String] val | None) = None,
    issue_type: (String | None) = None,
    milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    """
    Creates an issue at a trusted collection URL. If your credentials
    include a token, the request sends it to that URL.
    """
    let p = Promise[IssueOrError]
    let r = req.ResultReceiver[Issue](p, IssueJSONConverter)
    let json =
      _IssueWriteBody(
        title,
        body,
        None,
        labels,
        assignees,
        issue_type,
        milestone)
    req.JSONRequester.post(creds, url, json, r)
    p

primitive UpdateIssue
  """
  Edits, closes, or reopens an issue.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    title: (String | None) = None,
    body: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    labels: (Array[String] val | None) = None,
    assignees: (Array[String] val | None) = None,
    issue_type: (String | None) = None,
    milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    """
    A pull request number targets that pull request. To edit only issues,
    fetch the issue and check `issue.pull_request is None` first.

    `None` omits a field. Pass `StateClosed` to close the issue or
    `StateOpen` to reopen it. An empty body string sends `"body": ""`.
    Each supplied array replaces the entire set of labels or assignees.
    An empty array clears that set.

    Use label names, assignee logins, an issue type name, and a milestone
    number. GitHub can silently ignore these fields without push access.
    Check `labels` and `assignees` on the returned `Issue`. If `assignees`
    is `None`, the assignments are unknown. The result omits the type and
    milestone. You can set the type and milestone but cannot clear them.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      creds,
      title,
      body,
      state,
      labels,
      assignees,
      issue_type,
      milestone)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    title: (String | None) = None,
    body: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    labels: (Array[String] val | None) = None,
    assignees: (Array[String] val | None) = None,
    issue_type: (String | None) = None,
    milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/issues{/number}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      by_url(
        tpl.expand(vars),
        creds,
        title,
        body,
        state,
        labels,
        assignees,
        issue_type,
        milestone)
    | let e: ut.URITemplateParseError =>
      Promise[IssueOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials,
    title: (String | None) = None,
    body: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    labels: (Array[String] val | None) = None,
    assignees: (Array[String] val | None) = None,
    issue_type: (String | None) = None,
    milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    """
    Updates an issue at a trusted API URL. If your credentials
    include a token, the request sends it to that URL.
    """
    let p = Promise[IssueOrError]
    let r = req.ResultReceiver[Issue](p, IssueJSONConverter)
    let json =
      _IssueWriteBody(
        title,
        body,
        state,
        labels,
        assignees,
        issue_type,
        milestone)
    req.JSONRequester.patch(creds, url, json, r)
    p

primitive _IssueWriteBody
  """
  Both operations omit absent fields. A supplied empty array clears the
  corresponding set on update.
  """
  fun apply(
    title: (String | None),
    body: (String | None),
    state: (StateOpen | StateClosed | None),
    labels: (Array[String] val | None),
    assignees: (Array[String] val | None),
    issue_type: (String | None),
    milestone: (I64 | None))
    : String val
  =>
    var obj = JSONObject
    match title
    | let t: String => obj = obj.update("title", t)
    end
    match body
    | let b: String => obj = obj.update("body", b)
    end
    match state
    | let s: (StateOpen | StateClosed) =>
      obj = obj.update("state", s.query_value())
    end
    match labels
    | let names: Array[String] val =>
      obj = obj.update("labels", _StringArrayJSON(names))
    end
    match assignees
    | let logins: Array[String] val =>
      obj = obj.update("assignees", _StringArrayJSON(logins))
    end
    match issue_type
    | let kind: String => obj = obj.update("type", kind)
    end
    match milestone
    | let n: I64 => obj = obj.update("milestone", n)
    end
    obj.print()

primitive _StringArrayJSON
  fun apply(values: Array[String] val): JSONArray =>
    var result = JSONArray
    for value in values.values() do result = result.push(value) end
    result
