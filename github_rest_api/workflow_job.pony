use "json"
use "promises"
use req = "request"

type WorkflowJobOrError is (WorkflowJob | req.RequestError)
  """
  The result of fetching a GitHub Actions workflow job.
  """

class val WorkflowJob
  """
  A job in a GitHub Actions workflow run. Check `conclusion` for the
  result. A completed job can fail. GitHub can return new status and
  conclusion strings. A null result maps to `None`.

  Use `run_id` and `run_attempt` to identify the attempt when GitHub
  supplies both. An empty `steps` array means GitHub reported no steps.
  `None` means GitHub omitted the array or returned null. This model
  omits runner details, labels and check run fields.
  """
  let id: I64
  let run_id: I64
  let name: String
  let head_sha: String
  let url: String
  let status: String
  let created_at: String
  let started_at: String
  let workflow_name: (String | None)
  let head_branch: (String | None)
  let html_url: (String | None)
  let completed_at: (String | None)
  let conclusion: (String | None)
  let run_attempt: (I64 | None)
  let steps: (Array[WorkflowStep] val | None)

  new val create(
    id': I64,
    run_id': I64,
    name': String,
    head_sha': String,
    url': String,
    status': String,
    created_at': String,
    started_at': String,
    workflow_name': (String | None),
    head_branch': (String | None),
    html_url': (String | None),
    completed_at': (String | None),
    conclusion': (String | None),
    run_attempt': (I64 | None),
    steps': (Array[WorkflowStep] val | None))
  =>
    """
    Supply the job fields in API form. Use `None` for unavailable values.
    """
    id = id'
    run_id = run_id'
    name = name'
    head_sha = head_sha'
    url = url'
    status = status'
    created_at = created_at'
    started_at = started_at'
    workflow_name = workflow_name'
    head_branch = head_branch'
    html_url = html_url'
    completed_at = completed_at'
    conclusion = conclusion'
    run_attempt = run_attempt'
    steps = steps'

class val WorkflowStep
  """
  One step in a workflow job. Use `number` for the step number GitHub
  reports. A step can lack a result or timestamps.
  """
  let name: String
  let status: String
  let number: I64
  let conclusion: (String | None)
  let started_at: (String | None)
  let completed_at: (String | None)

  new val create(
    name': String,
    status': String,
    number': I64,
    conclusion': (String | None),
    started_at': (String | None),
    completed_at': (String | None))
  =>
    """
    Use `None` for an unavailable result or timestamp.
    """
    name = name'
    status = status'
    number = number'
    conclusion = conclusion'
    started_at = started_at'
    completed_at = completed_at'

primitive WorkflowJobJSONConverter is req.JSONConverter[WorkflowJob]
  """
  Converts a workflow job and its steps.
  """
  fun apply(json: JSONNav, creds: req.Credentials): WorkflowJob ? =>
    """
    Accepts missing or null `run_attempt`, `steps` and step timestamps.
    The keys `workflow_name`, `head_branch`, `html_url`, `completed_at`
    and `conclusion` must exist even when they hold null. Each step
    must also have a `conclusion` key.
    """
    let attempt = json("run_attempt")
    WorkflowJob(
      json("id").as_i64()?,
      json("run_id").as_i64()?,
      json("name").as_string()?,
      json("head_sha").as_string()?,
      json("url").as_string()?,
      json("status").as_string()?,
      json("created_at").as_string()?,
      json("started_at").as_string()?,
      JSONNavUtil.string_or_none(json("workflow_name"))?,
      JSONNavUtil.string_or_none(json("head_branch"))?,
      JSONNavUtil.string_or_none(json("html_url"))?,
      JSONNavUtil.string_or_none(json("completed_at"))?,
      JSONNavUtil.string_or_none(json("conclusion"))?,
      if _JSONAbsentOrNull(attempt) then None else attempt.as_i64()? end,
      _steps(json("steps"))?)

  fun _steps(nav: JSONNav): (Array[WorkflowStep] val | None) ? =>
    if _JSONAbsentOrNull(nav) then return None end
    let steps = recover trn Array[WorkflowStep] end
    for item in nav.as_array()?.values() do
      let step = JSONNav(item)
      steps.push(WorkflowStep(
        step("name").as_string()?,
        step("status").as_string()?,
        step("number").as_i64()?,
        JSONNavUtil.string_or_none(step("conclusion"))?,
        _optional_string(step("started_at"))?,
        _optional_string(step("completed_at"))?))
    end
    consume steps

  fun _optional_string(nav: JSONNav): (String | None) ? =>
    if _JSONAbsentOrNull(nav) then None else nav.as_string()? end

primitive GetWorkflowJob
  """
  Fetches a GitHub Actions workflow job by ID. Public jobs need no
  token. For private repositories use a fine-grained token with Actions
  read access or a classic personal access token with the `repo` scope.
  """
  fun apply(owner: String, repo: String, job_id: I64, creds: req.Credentials)
    : Promise[WorkflowJobOrError]
  =>
    """
    Pass the job ID from `GetWorkflowRunJobs`.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at("https://api.github.com", owner, repo, job_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    job_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowJobOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), job_id, creds)

  fun _get(
    repository_url: (String | req.InvalidURL),
    job_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowJobOrError]
  =>
    let p = Promise[WorkflowJobOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      let r = req.ResultReceiver[WorkflowJob](p, WorkflowJobJSONConverter)
      let target: String = url + "/actions/jobs/" + job_id.string()
      req.JSONRequester.get(creds, target, r)
    | let e: req.InvalidURL => p(e)
    end
    p

type WorkflowJobFilter is (LatestWorkflowJobs | AllWorkflowJobs)
  """
  Selects which attempts to include when listing jobs.
  """

primitive LatestWorkflowJobs
  """
  Use GitHub's default `latest` filter for the workflow run.
  """
  fun query_value(): String =>
    """
    GitHub's filter value for the latest jobs.
    """
    "latest"

primitive AllWorkflowJobs
  """
  Include jobs from earlier attempts as well.
  """
  fun query_value(): String =>
    """
    GitHub's filter value for all jobs.
    """
    "all"

primitive GetWorkflowRunJobs
  """
  Lists jobs for a GitHub Actions run. Public jobs need no token.
  For private repositories use a fine-grained token with Actions read
  access or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    filter: (WorkflowJobFilter | None) = None)
    : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
  =>
    """
    GitHub applies the `latest` filter by default. Use
    `where filter = AllWorkflowJobs` to include earlier attempts.
    Set the page size with `MakePerPage`. Use `next_page` for more
    jobs. The page omits GitHub's total count.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      run_id,
      creds,
      per_page,
      filter)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    filter: (WorkflowJobFilter | None) = None)
    : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      let jobs: String = url + "/actions/runs/" + run_id.string() + "/jobs"
      _get(jobs, creds, per_page, filter)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[WorkflowJob] | req.RequestError)] .> apply(e)
    end

  fun _get(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None),
    filter: (WorkflowJobFilter | None))
    : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
  =>
    if url.contains("?") or url.contains("#") then
      let e = req.InvalidURL("Expected a jobs URL without a query or fragment")
      return Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
        .> apply(e)
    end
    let params = recover trn Array[(String, String)] end
    match per_page
    | let n: PerPage => params.push(("per_page", n().string()))
    end
    match filter
    | let f: WorkflowJobFilter => params.push(("filter", f.query_value()))
    end
    let target: String = url + req.QueryParams(consume params)
    _NamedArrayPage[WorkflowJob]("jobs", WorkflowJobJSONConverter)
      .fetch(target, creds)

primitive GetWorkflowRunAttemptJobs
  """
  List jobs for one attempt of a workflow run. Public jobs need no token.
  For private repositories use a fine-grained token with Actions read
  access or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    run_id: I64,
    attempt_number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
  =>
    """
    Use `WorkflowRun.id` and the attempt number. Attempts start at 1.
    GitHub validates both numbers. Use `MakePerPage` to set the page
    size and `next_page()` for more jobs. A 404 gives `UnexpectedStatus`.
    An empty string, `.` or `..` for `owner` or `repo` gives `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      run_id,
      attempt_number,
      creds,
      per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    attempt_number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      let run: String = url + "/actions/runs/" + run_id.string()
      _get(run, attempt_number, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[WorkflowJob] | req.RequestError)] .> apply(e)
    end

  fun _get(
    run_url: String,
    attempt_number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
  =>
    if run_url.contains("?") or run_url.contains("#") then
      let e = req.InvalidURL("Expected a run URL without a query or fragment")
      return Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
        .> apply(e)
    end
    let jobs: String =
      run_url + "/attempts/" + attempt_number.string() + "/jobs"
    GetWorkflowRunJobs._get(jobs, creds, per_page, None)
