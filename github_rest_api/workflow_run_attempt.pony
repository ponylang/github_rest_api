use "json"
use "promises"
use req = "request"

type WorkflowRunAttemptOrError is (WorkflowRunAttempt | req.RequestError)
  """
  The result of fetching one attempt of a workflow run.
  """

class val WorkflowRunAttempt
  """
  One attempt of a workflow run. The run keeps its `id` and `run_number`
  across attempts. The first `run_attempt` is 1. A completed attempt
  succeeded if `conclusion` is `"success"`.

  The `url` identifies the whole run. GitHub can also return an `html_url`
  for the whole run. Include `run_attempt` when sharing the link.

  Use a trusted `url`. `get_jobs` sends any token to that host.
  Use `WorkflowRun` for operations on the whole run, such as a rerun
  or cancellation.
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
  let created_at: String
  let updated_at: String
  let head_branch: (String | None)
  let status: (String | None)
  let conclusion: (String | None)
  let name: (String | None)
  let run_started_at: (String | None)
  let run_attempt: I64

  new val _create(
    creds: req.Credentials,
    run: WorkflowRun,
    attempt_number: I64)
  =>
    _creds = creds
    id = run.id
    workflow_id = run.workflow_id
    run_number = run.run_number
    head_sha = run.head_sha
    event = run.event
    display_title = run.display_title
    path = run.path
    url = run.url
    html_url = run.html_url
    created_at = run.created_at
    updated_at = run.updated_at
    head_branch = run.head_branch
    status = run.status
    conclusion = run.conclusion
    name = run.name
    run_started_at = run.run_started_at
    run_attempt = attempt_number

  fun get_jobs(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
  =>
    """
    List jobs for this attempt even if the workflow runs again. Use
    `next_page()` on the result to fetch later pages. A query or fragment
    in `url` gives `InvalidURL`.
    """
    GetWorkflowRunAttemptJobs._get(url, run_attempt, _creds, per_page)

class val WorkflowRunAttemptJSONConverter
  is req.JSONConverter[WorkflowRunAttempt]
  """
  Convert a workflow run response for one requested attempt. Supply
  trusted JSON. The attempt uses `url` to fetch jobs with your credentials.
  """
  let _number: I64

  new val create(attempt_number: I64) =>
    """
    Pass the attempt number from the request.
    """
    _number = attempt_number

  fun apply(json: JSONNav, creds: req.Credentials): WorkflowRunAttempt ? =>
    """
    Use the requested number if `run_attempt` is absent or null.
    Reject a different number. See `WorkflowRunJSONConverter` for the
    other fields.
    """
    let run = WorkflowRunJSONConverter(json, creds)?
    match run.run_attempt
    | let n: I64 if n != _number => error
    end
    WorkflowRunAttempt._create(creds, run, _number)

primitive GetWorkflowRunAttempt
  """
  Fetch one attempt of a GitHub Actions workflow run. Public runs need
  no token. For private repositories use a fine-grained token with
  Actions read access or a classic personal access token with the
  `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    run_id: I64,
    attempt_number: I64,
    creds: req.Credentials)
    : Promise[WorkflowRunAttemptOrError]
  =>
    """
    Use `WorkflowRun.id` for `run_id`. Attempts start at 1. Read
    `status` and `conclusion` for the result. Call `get_jobs()` on
    the returned attempt to list its jobs. To list jobs across attempts,
    use `GetWorkflowRunJobs` with `AllWorkflowJobs`.

    If GitHub reports a different attempt number, the request gives
    `ConversionFailed`. An empty string, `.` or `..` for `owner` or `repo`
    gives `InvalidURL`. A 404 gives `UnexpectedStatus`.
    """
    _apply_at(
      "https://api.github.com", owner, repo, run_id, attempt_number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    attempt_number: I64,
    creds: req.Credentials)
    : Promise[WorkflowRunAttemptOrError]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      let run: String = url + "/actions/runs/" + run_id.string()
      _get(run, attempt_number, creds)
    | let e: req.InvalidURL => Promise[WorkflowRunAttemptOrError] .> apply(e)
    end

  fun _get(run_url: String, attempt_number: I64, creds: req.Credentials)
    : Promise[WorkflowRunAttemptOrError]
  =>
    let p = Promise[WorkflowRunAttemptOrError]
    match \exhaustive\ _WorkflowRunAttemptURL(run_url, attempt_number)
    | let target: String =>
      let r =
        req.ResultReceiver[WorkflowRunAttempt](
          p, WorkflowRunAttemptJSONConverter(attempt_number))
      req.JSONRequester.get(creds, target, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _WorkflowRunAttemptURL
  fun apply(run_url: String, attempt_number: I64): (String | req.InvalidURL) =>
    if run_url.contains("?") or run_url.contains("#") then
      req.InvalidURL("Expected a run URL without a query or fragment")
    else
      run_url + "/attempts/" + attempt_number.string()
    end
