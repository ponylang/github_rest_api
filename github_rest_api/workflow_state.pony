use "promises"
use req = "request"

primitive _WorkflowStateWrite
  fun apply(
    target: (String | req.InvalidURL),
    action: (EnableWorkflow | DisableWorkflow),
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    match \exhaustive\ target
    | let url: String =>
      if url.contains("?") or url.contains("#") then
        let msg = "Expected a workflow URL without a query or fragment"
        return p .> apply(req.InvalidURL(msg))
      end
      let suffix =
        match \exhaustive\ action
        | EnableWorkflow => "/enable"
        | DisableWorkflow => "/disable"
        end
      req.NoContentRequester.put(
        creds, url + suffix, req.DeletedResultReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p

primitive EnableWorkflow
  """
  Enable a GitHub Actions workflow. GitHub sets its state to
  `active`. Use a fine-grained token with Actions write
  access or a classic token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass the workflow file name or its decimal ID as a string. An empty
    string, `.` or `..` for `owner`, `repo` or `workflow` gives `InvalidURL`.
    This operation affects future triggers. To cancel a specific run,
    use `CancelWorkflowRun`.

    `Deleted` means GitHub returned 204. The workflow stays in place.
    Use `GetWorkflow` to check the state before retrying a failed write.
    """
    _apply_at("https://api.github.com", owner, repo, workflow, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let url = _WorkflowURL(_RepositoryURL(base_url, owner, repo), workflow)
    _WorkflowStateWrite(url, this, creds)

primitive DisableWorkflow
  """
  Disable a GitHub Actions workflow. GitHub sets its state to
  `disabled_manually`. Use a fine-grained token with Actions write
  access or a classic token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass the workflow file name or its decimal ID as a string. An empty
    string, `.` or `..` for `owner`, `repo` or `workflow` gives `InvalidURL`.
    This operation affects future triggers. To cancel a specific run,
    use `CancelWorkflowRun`.

    `Deleted` means GitHub returned 204. The workflow stays in place.
    Use `GetWorkflow` to check the state before retrying a failed write.
    """
    _apply_at("https://api.github.com", owner, repo, workflow, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    workflow: String,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let url = _WorkflowURL(_RepositoryURL(base_url, owner, repo), workflow)
    _WorkflowStateWrite(url, this, creds)
