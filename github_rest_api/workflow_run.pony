use "json"
use "promises"
use req = "request"

type WorkflowRunOrError is (WorkflowRun | req.RequestError)
  """
  The result of fetching a GitHub Actions workflow run.
  """

class val WorkflowRun
  """
  A GitHub Actions workflow run. Use `id` to fetch this run again.
  GitHub assigns a `run_number` within each workflow. A rerun keeps
  the ID and run number and increments `run_attempt`.

  Check `conclusion` for the result. A `status` of `"completed"` means
  the run finished. The run succeeded if `conclusion` is `"success"`.
  GitHub can return null for the head branch, status or conclusion.
  These fields then hold `None`.

  The model omits nested objects such as commits and pull requests.
  Use `html_url` to view the run in a browser.
  """
  let _creds: req.Credentials
  let id: I64
  let workflow_id: I64
  let run_number: I64
  let head_sha: String
  let event: String
  let display_title: String
  let path: String
  let url: String
  let html_url: String
  let jobs_url: String
  let created_at: String
  let updated_at: String
  let head_branch: (String | None)
  let status: (String | None)
  let conclusion: (String | None)
  let name: (String | None)
  let run_started_at: (String | None)
  let run_attempt: (I64 | None)

  new val create(
    creds: req.Credentials,
    id': I64,
    workflow_id': I64,
    run_number': I64,
    head_sha': String,
    event': String,
    display_title': String,
    path': String,
    url': String,
    html_url': String,
    jobs_url': String,
    created_at': String,
    updated_at': String,
    head_branch': (String | None),
    status': (String | None),
    conclusion': (String | None),
    name': (String | None),
    run_started_at': (String | None),
    run_attempt': (I64 | None))
  =>
    """
    Supply the credentials for this run and trusted API URLs. Use
    `None` for a result that GitHub has yet to report.
    """
    _creds = creds
    id = id'
    workflow_id = workflow_id'
    run_number = run_number'
    head_sha = head_sha'
    event = event'
    display_title = display_title'
    path = path'
    url = url'
    html_url = html_url'
    jobs_url = jobs_url'
    created_at = created_at'
    updated_at = updated_at'
    head_branch = head_branch'
    status = status'
    conclusion = conclusion'
    name = name'
    run_started_at = run_started_at'
    run_attempt = run_attempt'

primitive WorkflowRunJSONConverter is req.JSONConverter[WorkflowRun]
  """
  Converts a workflow run. Use trusted JSON when supplying a token.
  """
  fun apply(json: JSONNav, creds: req.Credentials): WorkflowRun ? =>
    """
    Accepts missing or null values for `name`, `run_started_at` and
    `run_attempt`. The keys `head_branch`, `status` and `conclusion`
    must exist even when they hold null.
    """
    let attempt = json("run_attempt")
    WorkflowRun(
      creds,
      json("id").as_i64()?,
      json("workflow_id").as_i64()?,
      json("run_number").as_i64()?,
      json("head_sha").as_string()?,
      json("event").as_string()?,
      json("display_title").as_string()?,
      json("path").as_string()?,
      json("url").as_string()?,
      json("html_url").as_string()?,
      json("jobs_url").as_string()?,
      json("created_at").as_string()?,
      json("updated_at").as_string()?,
      JSONNavUtil.string_or_none(json("head_branch"))?,
      JSONNavUtil.string_or_none(json("status"))?,
      JSONNavUtil.string_or_none(json("conclusion"))?,
      _optional_string(json("name"))?,
      _optional_string(json("run_started_at"))?,
      if _JSONAbsentOrNull(attempt) then None else attempt.as_i64()? end)

  fun _optional_string(nav: JSONNav): (String | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_string()? end

primitive GetWorkflowRun
  """
  Fetches a GitHub Actions workflow run by ID. Public runs need no
  token. For private repositories use a fine-grained token with Actions
  read access or a classic personal access token with the `repo` scope.
  """
  fun apply(owner: String, repo: String, run_id: I64, creds: req.Credentials)
    : Promise[WorkflowRunOrError]
  =>
    """
    Pass the run ID, such as `workflow_run_id` from a `WorkflowDispatch`.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at("https://api.github.com", owner, repo, run_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowRunOrError]
  =>
    _get(_ActionsRepositoryURL(base_url, owner, repo), run_id, creds)

  fun _get(
    repository_url: (String | req.InvalidURL),
    run_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowRunOrError]
  =>
    let p = Promise[WorkflowRunOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      let r = req.ResultReceiver[WorkflowRun](p, WorkflowRunJSONConverter)
      let target: String = url + "/actions/runs/" + run_id.string()
      req.JSONRequester.get(creds, target, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive GetRepositoryWorkflowRuns
  """
  Lists GitHub Actions workflow runs for a repository. Public runs need
  no token. For private repositories use a fine-grained token with Actions
  read access or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    branch: String = "",
    event: String = "",
    head_sha: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
  =>
    """
    Filter by branch name, triggering event such as `push`, or head
    commit SHA. Use named arguments to distinguish the filters, as in
    `GetRepositoryWorkflowRuns(owner, repo, creds where event = "push")`.

    Empty filters have no effect. GitHub limits a filtered
    search to 1,000 runs. Use `MakePerPage` to set the page size and
    `next_page` to get more runs. The page omits GitHub's total count.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      branch,
      event,
      head_sha,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    branch: String = "",
    event: String = "",
    head_sha: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
  =>
    _get(
      _ActionsRepositoryURL(base_url, owner, repo),
      creds,
      branch,
      event,
      head_sha,
      per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    creds: req.Credentials,
    branch: String,
    event: String,
    head_sha: String,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
  =>
    let p = Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
    match \exhaustive\ repository_url
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      if branch != "" then params.push(("branch", branch)) end
      if event != "" then params.push(("event", event)) end
      if head_sha != "" then params.push(("head_sha", head_sha)) end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      let r =
        PaginatedResultReceiver[WorkflowRun]._with_page_converter(
          p, _WorkflowRunsPage)
      let target: String =
        url + "/actions/runs" + req.QueryParams(consume params)
      req.LinkedJSONRequester(creds, target, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _WorkflowRunsPage is _PageJSONConverter[WorkflowRun]
  fun apply(json: JSONNav, link_header: String, creds: req.Credentials)
    : PaginatedList[WorkflowRun] ?
  =>
    let runs = recover trn Array[WorkflowRun] end
    for item in json("workflow_runs").as_array()?.values() do
      runs.push(WorkflowRunJSONConverter(JSONNav(item), creds)?)
    end
    (let prev, let next) = _ExtractPaginationLinks(link_header)
    PaginatedList[WorkflowRun]._from_page(creds, this, consume runs, prev, next)
