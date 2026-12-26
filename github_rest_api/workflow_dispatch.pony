use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type WorkflowDispatchOrError is (WorkflowDispatch | req.RequestError)
  """
  The result of asking GitHub to start a workflow.
  """

class val WorkflowDispatch
  """
  Identifies the run that GitHub created. Use `run_url` for the API or
  `html_url` to follow the run in a browser. The workflow can still fail.
  """
  let workflow_run_id: I64
  let run_url: String
  let html_url: String

  new val create(workflow_run_id': I64, run_url': String, html_url': String) =>
    """
    Records the run ID and the API and web URLs.
    """
    workflow_run_id = workflow_run_id'
    run_url = run_url'
    html_url = html_url'

primitive WorkflowDispatchJSONConverter is req.JSONConverter[WorkflowDispatch]
  """
  Converts a successful workflow dispatch response.
  """
  fun apply(json: JSONNav, creds: req.Credentials): WorkflowDispatch ? =>
    """
    Requires a run ID and both URLs.
    """
    WorkflowDispatch(
      json("workflow_run_id").as_i64()?,
      json("run_url").as_string()?,
      json("html_url").as_string()?)

primitive DispatchWorkflow
  """
  Starts a GitHub Actions workflow that accepts `workflow_dispatch`.
  Use a fine-grained token with Actions write access or a classic personal
  access token with the `repo` scope.

  Check recent runs before retrying a failed request. GitHub can start
  the workflow even if you do not receive the run ID.
  """
  fun apply(
    owner: String,
    repo: String,
    workflow: String,
    git_ref: String,
    creds: req.Credentials,
    inputs: (Array[(String, (String | Bool | I64))] val | None) = None)
    : Promise[WorkflowDispatchOrError]
  =>
    """
    Pass the workflow file name or its decimal ID as a string. Use a branch
    or tag name for `git_ref`. An empty string, `.` or `..` for `owner`,
    `repo` or `workflow` causes `InvalidURL` before a connection opens.

    GitHub allows at most 25 named inputs. Pass strings for choices and
    environments. You can also pass booleans and integers. The last value
    for a repeated name wins. `None` omits `inputs` so GitHub can use the
    workflow defaults. An empty array sends an empty object.
    """
    _apply_at(
      "https://api.github.com", owner, repo, workflow, git_ref, creds, inputs)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    workflow: String,
    git_ref: String,
    creds: req.Credentials,
    inputs: (Array[(String, (String | Bool | I64))] val | None) = None)
    : Promise[WorkflowDispatchOrError]
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL =>
      return Promise[WorkflowDispatchOrError] .> apply(e)
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL =>
      return Promise[WorkflowDispatchOrError] .> apply(e)
    end
    match \exhaustive\ ut.URITemplateParse(base_url + "/repos{/owner}{/repo}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      _dispatch(tpl.expand(vars), workflow, git_ref, creds, inputs)
    | let e: ut.URITemplateParseError =>
      Promise[WorkflowDispatchOrError] .> apply(req.InvalidURL(e.message))
    end

  fun _dispatch(
    repository_url: String,
    workflow: String,
    git_ref: String,
    creds: req.Credentials,
    inputs: (Array[(String, (String | Bool | I64))] val | None))
    : Promise[WorkflowDispatchOrError]
  =>
    let p = Promise[WorkflowDispatchOrError]
    if repository_url.contains("?") or repository_url.contains("#") then
      return p .> apply(req.InvalidURL(
        "Expected a repository URL without a query or fragment"))
    end
    match \exhaustive\ _ExpandTemplateSegment(
      "/actions/workflows{/workflow}/dispatches",
      "workflow",
      "Workflow",
      workflow,
      "Expected a workflow file name or ID")
    | let suffix: String =>
      var obj = JSONObject.update("ref", git_ref)
      match inputs
      | let pairs: Array[(String, (String | Bool | I64))] val =>
        var values = JSONObject
        for (key, value) in pairs.values() do
          values = values.update(key, value)
        end
        obj = obj.update("inputs", values)
      end
      let r =
        req.ResultReceiver[WorkflowDispatch](p, WorkflowDispatchJSONConverter)
      req.JSONRequester.post_ok(creds, repository_url + suffix, obj.print(), r)
    | let e: req.InvalidURL => p(e)
    end
    p
