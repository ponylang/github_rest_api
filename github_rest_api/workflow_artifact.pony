use "json"
use "promises"
use req = "request"

type WorkflowArtifactOrError is (WorkflowArtifact | req.RequestError)
  """
  The result of fetching metadata for one GitHub Actions artifact.
  """

class val WorkflowArtifact
  """
  Metadata for an artifact that a GitHub Actions workflow uploaded.
  Check `expired` before using the artifact. GitHub can omit the digest
  or the ID of the run that produced the artifact. Those fields then
  hold `None`. A null timestamp causes `ConversionFailed`.

  `archive_download_url` identifies the API endpoint for the archive.
  Fetching a `WorkflowArtifact` does not download the archive.
  """
  let id: I64
  let name: String
  let size_in_bytes: I64
  let url: String
  let archive_download_url: String
  let expired: Bool
  let created_at: String
  let updated_at: String
  let expires_at: String
  let digest: (String | None)
  let workflow_run_id: (I64 | None)

  new val create(
    id': I64,
    name': String,
    size_in_bytes': I64,
    url': String,
    archive_download_url': String,
    expired': Bool,
    created_at': String,
    updated_at': String,
    expires_at': String,
    digest': (String | None),
    workflow_run_id': (I64 | None))
  =>
    """
    Use `None` for an unavailable digest or run ID.
    """
    id = id'
    name = name'
    size_in_bytes = size_in_bytes'
    url = url'
    archive_download_url = archive_download_url'
    expired = expired'
    created_at = created_at'
    updated_at = updated_at'
    expires_at = expires_at'
    digest = digest'
    workflow_run_id = workflow_run_id'

primitive WorkflowArtifactJSONConverter is req.JSONConverter[WorkflowArtifact]
  """
  Converts one artifact from a list or a single artifact response.
  """
  fun apply(json: JSONNav, creds: req.Credentials): WorkflowArtifact ? =>
    """
    Requires a string for each timestamp.
    Accepts missing or null values for `digest` and `workflow_run`.
    If the run includes an ID, it must be an integer.
    """
    let digest = json("digest")
    let run = json("workflow_run")
    let run_id =
      if not _JSONAbsentOrNull(run) then
        run.as_object()?
        let id = run("id")
        if id.json() isnt JSONNotFound then id.as_i64()? end
      end
    WorkflowArtifact(
      json("id").as_i64()?,
      json("name").as_string()?,
      json("size_in_bytes").as_i64()?,
      json("url").as_string()?,
      json("archive_download_url").as_string()?,
      json("expired").as_bool()?,
      json("created_at").as_string()?,
      json("updated_at").as_string()?,
      json("expires_at").as_string()?,
      if _JSONAbsentOrNull(digest) then None else digest.as_string()? end,
      run_id)

primitive GetWorkflowArtifact
  """
  Fetches artifact metadata by ID. Public repositories need no
  token. For private repositories use a fine-grained token with Actions
  read access or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    artifact_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowArtifactOrError]
  =>
    """
    Use an artifact ID from `GetRepositoryWorkflowArtifacts` or
    `GetWorkflowRunArtifacts`.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at("https://api.github.com", owner, repo, artifact_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    artifact_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowArtifactOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), artifact_id, creds)

  fun _get(
    repository_url: (String | req.InvalidURL),
    artifact_id: I64,
    creds: req.Credentials)
    : Promise[WorkflowArtifactOrError]
  =>
    let p = Promise[WorkflowArtifactOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      let r =
        req.ResultReceiver[WorkflowArtifact](p, WorkflowArtifactJSONConverter)
      let target: String = url + "/actions/artifacts/" + artifact_id.string()
      req.JSONRequester.get(creds, target, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive DeleteWorkflowArtifact
  """
  Permanently delete one GitHub Actions artifact. A fine-grained token
  needs write access to Actions. A classic token needs the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    artifact_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Use `WorkflowArtifact.id`. Check the artifact name and run before
    deletion. GitHub validates the ID. An empty string, `.` or `..` for
    `owner` or `repo` causes `InvalidURL`. A 204 response gives `Deleted`.
    If the outcome is uncertain, check the artifact before you retry.
    """
    _apply_at("https://api.github.com", owner, repo, artifact_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    artifact_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    _delete(_RepositoryURL(base_url, owner, repo), artifact_id, creds)

  fun _delete(
    repository_url: (String | req.InvalidURL),
    artifact_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String = url + "/actions/artifacts/" + artifact_id.string()
      req.NoContentRequester.delete(creds, target, req.DeletedResultReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p

primitive GetRepositoryWorkflowArtifacts
  """
  Lists artifact metadata for a repository. Public repositories
  need no token. For private repositories use a fine-grained token
  with Actions read access or a classic token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    artifact_name: String = "")
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    """
    Pass an exact artifact name to filter the list. An empty name
    omits the filter. Use `MakePerPage` to set the page size and
    `next_page` to get more artifacts. The page omits the total count.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      per_page,
      artifact_name)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    artifact_name: String = "")
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), creds, per_page, artifact_name)

  fun _get(
    repository_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None),
    artifact_name: String)
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      _ListWorkflowArtifacts(
        url + "/actions/artifacts", creds, per_page, artifact_name, None)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)] .> apply(e)
    end

primitive GetWorkflowRunArtifacts
  """
  Lists artifact metadata for a workflow run. Public repositories
  need no token. For private repositories use a fine-grained token
  with Actions read access or a classic token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    artifact_name: String = "",
    direction: (SortDirection | None) = None)
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    """
    Pass an exact artifact name to filter the list. An empty name
    omits the filter. Use `MakePerPage` to set the page size and
    `next_page` to get more artifacts. The page omits the total count.
    GitHub sorts in descending order unless you pass `SortAscending`.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      run_id,
      creds,
      per_page,
      artifact_name,
      direction)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    run_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    artifact_name: String = "",
    direction: (SortDirection | None) = None)
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      let run_url: String = url + "/actions/runs/" + run_id.string()
      _get(run_url, creds, per_page, artifact_name, direction)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)] .> apply(e)
    end

  fun _get(
    run_url: String,
    creds: req.Credentials,
    per_page: (PerPage | None),
    artifact_name: String,
    direction: (SortDirection | None))
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    if run_url.contains("?") or run_url.contains("#") then
      let e = req.InvalidURL("Expected a run URL without a query or fragment")
      return Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
        .> apply(e)
    end
    _ListWorkflowArtifacts(
      run_url + "/artifacts", creds, per_page, artifact_name, direction)

primitive _ListWorkflowArtifacts
  fun apply(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None),
    artifact_name: String,
    direction: (SortDirection | None))
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    let params = recover trn Array[(String, String)] end
    match per_page
    | let n: PerPage => params.push(("per_page", n().string()))
    end
    if artifact_name != "" then params.push(("name", artifact_name)) end
    match direction
    | let d: SortDirection => params.push(("direction", d.query_value()))
    end
    let target: String = url + req.QueryParams(consume params)
    _NamedArrayPage[WorkflowArtifact](
      "artifacts", WorkflowArtifactJSONConverter)
      .fetch(target, creds)
