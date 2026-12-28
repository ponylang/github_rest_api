use "json"
use "promises"
use req = "request"

type WorkflowRunRequestOrError is
  (WorkflowRunRequestAccepted | req.RequestError)
  """
  The result of requesting a workflow rerun or cancellation.
  """

primitive WorkflowRunRequestAccepted
  """
  GitHub accepted a rerun or cancellation request. Fetch the run again
  to check its status. Acceptance does not mean the operation finished.
  """

actor _WorkflowRunRequestReceiver is req.DeleteResultReceiver
  let _result: Promise[WorkflowRunRequestOrError]

  new create(result: Promise[WorkflowRunRequestOrError]) =>
    _result = result

  be success() => _result(WorkflowRunRequestAccepted)

  be failure(err: req.RequestError) => _result(err)

primitive _WorkflowRunControl
  fun run_url(base_url: String, owner: String, repo: String, run_id: I64)
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String => url + "/actions/runs/" + run_id.string()
    | let e: req.InvalidURL => e
    end

  fun apply(
    target: (String | req.InvalidURL),
    operation:
      (RerunWorkflowRun | RerunFailedWorkflowJobs | RerunWorkflowJob
        | CancelWorkflowRun),
    creds: req.Credentials,
    debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    let p = Promise[WorkflowRunRequestOrError]
    match \exhaustive\ target
    | let url: String =>
      if url.contains("?") or url.contains("#") then
        let msg = "Expected a workflow run URL without a query or fragment"
        return p .> apply(req.InvalidURL(msg))
      end
      let receiver = _WorkflowRunRequestReceiver(p)
      let suffix =
        match \exhaustive\ operation
        | CancelWorkflowRun =>
          req.NoContentRequester.post_accepted(creds, url + "/cancel", receiver)
          return p
        | RerunWorkflowRun | RerunWorkflowJob => "/rerun"
        | RerunFailedWorkflowJobs => "/rerun-failed-jobs"
        end
      let body = JSONObject.update("enable_debug_logging", debug_logging)
      req.NoContentRequester.post_created(
        creds, url + suffix, body.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive RerunWorkflowRun
  """
  Rerun all jobs in a workflow run.
  A fine-grained token needs write access to Actions.
  """
  fun apply(
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    enable_debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    """
    Pass the run ID, not the run number or attempt.
    A rerun can repeat side effects. Set `enable_debug_logging` to
    `true` to include runner and step diagnostics in the logs.
    GitHub can accept the request before the operation finishes.
    Check the run before you retry a failed request.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      run_id,
      creds,
      enable_debug_logging)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    enable_debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    let url = _WorkflowRunControl.run_url(base_url, owner, repo, run_id)
    _WorkflowRunControl(url, this, creds, enable_debug_logging)

primitive RerunWorkflowJob
  """
  Rerun one job and its dependent jobs.
  A fine-grained token needs write access to Actions. A classic
  token needs the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    job_id: I64,
    creds: req.Credentials,
    enable_debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    """
    Pass `WorkflowJob.id`. The run ID identifies the entire run.
    A rerun can repeat side effects. Set `enable_debug_logging` to
    `true` to include runner and step diagnostics in the logs.
    GitHub can accept the request before the operation finishes.
    Check the run before you retry a failed request.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      job_id,
      creds,
      enable_debug_logging)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    job_id: I64,
    creds: req.Credentials,
    enable_debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    _rerun(
      _RepositoryURL(base_url, owner, repo),
      job_id,
      creds,
      enable_debug_logging)

  fun _rerun(
    repository_url: (String | req.InvalidURL),
    job_id: I64,
    creds: req.Credentials,
    enable_debug_logging: Bool)
    : Promise[WorkflowRunRequestOrError]
  =>
    let target: (String | req.InvalidURL) =
      match \exhaustive\ repository_url
      | let url: String => url + "/actions/jobs/" + job_id.string()
      | let e: req.InvalidURL => e
      end
    _WorkflowRunControl(target, this, creds, enable_debug_logging)

primitive RerunFailedWorkflowJobs
  """
  Rerun the failed jobs and their dependent jobs.
  A fine-grained token needs write access to Actions.
  """
  fun apply(
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    enable_debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    """
    Pass the run ID, not the run number or attempt.
    A rerun can repeat side effects. Set `enable_debug_logging` to
    `true` to include runner and step diagnostics in the logs.
    GitHub can accept the request before the operation finishes.
    Check the run before you retry a failed request.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      run_id,
      creds,
      enable_debug_logging)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    enable_debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    let url = _WorkflowRunControl.run_url(base_url, owner, repo, run_id)
    _WorkflowRunControl(url, this, creds, enable_debug_logging)

primitive CancelWorkflowRun
  """
  Request cancellation of a workflow run.
  A fine-grained token needs write access to Actions.
  """
  fun apply(
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowRunRequestOrError]
  =>
    """
    Pass the run ID, not the run number or attempt.
    GitHub can finish the run before cancellation takes effect.
    GitHub can accept the request before the operation finishes.
    Check the run before you retry a failed request.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at("https://api.github.com", owner, repo, run_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowRunRequestOrError]
  =>
    let url = _WorkflowRunControl.run_url(base_url, owner, repo, run_id)
    _WorkflowRunControl(url, this, creds)
