use "json"
use "promises"
use req = "request"

type WorkflowOrError is (Workflow | req.RequestError)
  """
  The result of fetching a GitHub Actions workflow.
  """

class val Workflow
  """
  A GitHub Actions workflow. The workflow describes what can run.
  A `WorkflowRun` describes one execution. Check `state` for values such as
  "active" or "disabled_manually". The model keeps unknown states.
  `deleted_at` is `None` when GitHub omits the deletion time.

  Use a trusted API URL. `get_runs`, `enable` and `disable` send any token
  to the host in `url`. Code that receives this object can use its
  credentials to enable or disable the workflow. Use read-only credentials
  for inspection.
  """
  let _creds: req.Credentials
  let id: I64
  let name: String
  let path: String
  let state: String
  let url: String
  let html_url: String
  let badge_url: String
  let created_at: String
  let updated_at: String
  let deleted_at: (String | None)

  new val create(
    creds: req.Credentials,
    id': I64,
    name': String,
    path': String,
    state': String,
    url': String,
    html_url': String,
    badge_url': String,
    created_at': String,
    updated_at': String,
    deleted_at': (String | None) = None)
  =>
    """
    Supply a trusted `url'` because the host receives any token in `creds`.
    Check that the URL identifies the intended workflow. The write methods
    use that URL even if `id` identifies a different workflow.
    """
    _creds = creds
    id = id'
    name = name'
    path = path'
    state = state'
    url = url'
    html_url = html_url'
    badge_url = badge_url'
    created_at = created_at'
    updated_at = updated_at'
    deleted_at = deleted_at'

  fun enable(): Promise[req.DeletedOrError] =>
    """
    Enable this workflow. `Deleted` means success. This object's `state`
    stays unchanged. This method sends any token to the host in `url`.
    A query or fragment gives `InvalidURL`. See `EnableWorkflow` for
    permissions and retry guidance.
    """
    _WorkflowStateWrite(url, EnableWorkflow, _creds)

  fun disable(): Promise[req.DeletedOrError] =>
    """
    Disable this workflow. `Deleted` means success. This object's `state`
    stays unchanged. This method sends any token to the host in `url`.
    A query or fragment gives `InvalidURL`. See `DisableWorkflow` for
    permissions and retry guidance.
    """
    _WorkflowStateWrite(url, DisableWorkflow, _creds)

  fun get_runs(
    branch: String = "",
    event: String = "",
    head_sha: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
  =>
    """
    Lists runs of this workflow. See `GetWorkflowRuns` for filters.
    Use a trusted `url`. This method sends your token, if any, to that
    host. A query or fragment in `url` causes `InvalidURL`.
    """
    if url.contains("?") or url.contains("#") then
      Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
        .> apply(
          req.InvalidURL("Expected a workflow URL without a query or fragment"))
    else
      _WorkflowRuns(url + "/runs", _creds, branch, event, head_sha, per_page)
    end

primitive WorkflowJSONConverter is req.JSONConverter[Workflow]
  """
  Convert a workflow from trusted JSON. `get_runs`, `enable` and `disable`
  send any token to the host in `url`.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Workflow ? =>
    """
    Requires every modeled field except `deleted_at`. If present,
    `deleted_at` must be a string.
    """
    let deleted = json("deleted_at")
    Workflow(
      creds,
      json("id").as_i64()?,
      json("name").as_string()?,
      json("path").as_string()?,
      json("state").as_string()?,
      json("url").as_string()?,
      json("html_url").as_string()?,
      json("badge_url").as_string()?,
      json("created_at").as_string()?,
      json("updated_at").as_string()?,
      if deleted.json() is JSONNotFound then None else deleted.as_string()? end)

primitive _WorkflowURL
  fun apply(repository_url: (String | req.InvalidURL), workflow: String)
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ repository_url
    | let e: req.InvalidURL => e
    | let url: String =>
      match \exhaustive\ _ExpandTemplateSegment(
        "/actions/workflows{/workflow}",
        "workflow",
        "Workflow",
        workflow,
        "Expected a workflow file name or ID")
      | let suffix: String => url + suffix
      | let e: req.InvalidURL => e
      end
    end

primitive GetRepositoryWorkflows
  """
  Lists GitHub Actions workflows in a repository.
  Public repositories need no token. For private repositories use
  a fine-grained token with Actions read access or a classic personal
  access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Workflow] | req.RequestError)]
  =>
    """
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    Use `MakePerPage` to set the page size and `next_page` for more
    results. The page omits GitHub's total count.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Workflow] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Workflow] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      let target: String =
        url + "/actions/workflows" + req.QueryParams(consume params)
      _NamedArrayPage[Workflow]("workflows", WorkflowJSONConverter)
        .fetch(target, creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Workflow] | req.RequestError)] .> apply(e)
    end

primitive GetWorkflow
  """
  Fetches a GitHub Actions workflow.
  Public repositories need no token. For private repositories use
  a fine-grained token with Actions read access or a classic personal
  access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials)
    : Promise[WorkflowOrError]
  =>
    """
    Pass the workflow file name or its decimal ID as a string.
    An empty string, `.` or `..` for `owner`, `repo` or `workflow` causes
    `InvalidURL`.
    """
    _apply_at("https://api.github.com", owner, repo, workflow, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials)
    : Promise[WorkflowOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), workflow, creds)

  fun _get(
    repository_url: (String | req.InvalidURL),
    workflow: String,
    creds: req.Credentials)
    : Promise[WorkflowOrError]
  =>
    let p = Promise[WorkflowOrError]
    match \exhaustive\ _WorkflowURL(repository_url, workflow)
    | let url: String =>
      let r = req.ResultReceiver[Workflow](p, WorkflowJSONConverter)
      req.JSONRequester.get(creds, url, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive GetWorkflowRuns
  """
  Lists runs of one GitHub Actions workflow.
  Public repositories need no token. For private repositories use
  a fine-grained token with Actions read access or a classic personal
  access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials,
    branch: String = "",
    event: String = "",
    head_sha: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
  =>
    """
    Pass the workflow file name or its decimal ID as a string.
    An empty string, `.` or `..` for `owner`, `repo` or `workflow` causes
    `InvalidURL`.
    Filter by branch, event or head commit SHA. For example, pass
    `where event = "push"` to list push runs. Empty filters have no
    effect. GitHub limits filtered searches to 1,000 runs.
    Use `MakePerPage` to set the page size and `next_page` for more
    results. The page omits GitHub's total count.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      workflow,
      creds,
      branch,
      event,
      head_sha,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials,
    branch: String = "",
    event: String = "",
    head_sha: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
  =>
    let repo_url = _RepositoryURL(base_url, owner, repo)
    match \exhaustive\ _WorkflowURL(repo_url, workflow)
    | let url: String =>
      _WorkflowRuns(url + "/runs", creds, branch, event, head_sha, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[WorkflowRun] | req.RequestError)] .> apply(e)
    end
