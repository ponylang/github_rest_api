use "json"
use "promises"
use req = "request"

type CheckRunOrError is (CheckRun | req.RequestError)
  """
  The result of fetching a check run.
  """

class val CheckRun
  """
  A check run for a commit. Read `status` for progress and `conclusion`
  for the result. GitHub can return new values for both. A completed
  check can fail.

  Use `app_id` to distinguish checks from different apps with the same
  name. GitHub can return null for the app, check suite, web links,
  timestamps and result. These values map to `None`. The model omits
  check output, annotations, deployments and pull requests.
  Pass `id` to `GetCheckRunAnnotations` to read the annotations.
  If `check_suite_id` is present, pass it to `GetCheckSuiteRuns` to
  list checks in the same suite.
  """
  let id: I64
  let name: String
  let head_sha: String
  let url: String
  let status: String
  let conclusion: (String | None)
  let started_at: (String | None)
  let completed_at: (String | None)
  let html_url: (String | None)
  let details_url: (String | None)
  let app_id: (I64 | None)
  let check_suite_id: (I64 | None)

  new val create(
    id': I64,
    name': String,
    head_sha': String,
    url': String,
    status': String,
    conclusion': (String | None),
    started_at': (String | None),
    completed_at': (String | None),
    html_url': (String | None),
    details_url': (String | None),
    app_id': (I64 | None),
    check_suite_id': (I64 | None))
  =>
    """
    Use `None` for unavailable values.
    """
    id = id'
    name = name'
    head_sha = head_sha'
    url = url'
    status = status'
    conclusion = conclusion'
    started_at = started_at'
    completed_at = completed_at'
    html_url = html_url'
    details_url = details_url'
    app_id = app_id'
    check_suite_id = check_suite_id'

primitive CheckRunJSONConverter is req.JSONConverter[CheckRun]
  """
  Converts one check run from the GitHub Checks API.
  """
  fun apply(json: JSONNav, creds: req.Credentials): CheckRun ? =>
    """
    Requires the JSON keys for all fields, even when their values are
    null. The `app_id` and `check_suite_id` fields come from `app` and
    `check_suite`. Each non-null object must contain an integer `id`.
    """
    CheckRun(
      json("id").as_i64()?,
      json("name").as_string()?,
      json("head_sha").as_string()?,
      json("url").as_string()?,
      json("status").as_string()?,
      JSONNavUtil.string_or_none(json("conclusion"))?,
      JSONNavUtil.string_or_none(json("started_at"))?,
      JSONNavUtil.string_or_none(json("completed_at"))?,
      JSONNavUtil.string_or_none(json("html_url"))?,
      JSONNavUtil.string_or_none(json("details_url"))?,
      _id(json("app"))?,
      _id(json("check_suite"))?)

  fun _id(nav: JSONNav): (I64 | None) ? =>
    if nav.json() is None then None else nav("id").as_i64()? end

primitive GetCheckRun
  """
  Fetches a check run by ID. Public checks need no token.
  For private repositories use a fine-grained token with Checks read
  access or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    check_run_id: I64,
    creds: req.Credentials)
    : Promise[CheckRunOrError]
  =>
    """
    Pass the check run ID from `GetCommitCheckRuns`.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at("https://api.github.com", owner, repo, check_run_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    check_run_id: I64,
    creds: req.Credentials)
    : Promise[CheckRunOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), check_run_id, creds)

  fun _get(
    repository_url: (String | req.InvalidURL),
    check_run_id: I64,
    creds: req.Credentials)
    : Promise[CheckRunOrError]
  =>
    let p = Promise[CheckRunOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      let r = req.ResultReceiver[CheckRun](p, CheckRunJSONConverter)
      let target: String = url + "/check-runs/" + check_run_id.string()
      req.JSONRequester.get(creds, target, r)
    | let e: req.InvalidURL => p(e)
    end
    p

type CheckRunStatus is (QueuedChecks | InProgressChecks | CompletedChecks)
  """
  You can filter by `queued`, `in_progress` or `completed`. Without a
  status filter, the list can also include other statuses.
  """

primitive QueuedChecks
  """
  Select checks in the queue.
  """
  fun query_value(): String =>
    """
    Returns `queued` for the query string.
    """
    "queued"

primitive InProgressChecks
  """
  Select checks in progress.
  """
  fun query_value(): String =>
    """
    Returns `in_progress` for the query string.
    """
    "in_progress"

primitive CompletedChecks
  """
  Select completed checks regardless of their result.
  """
  fun query_value(): String =>
    """
    Returns `completed` for the query string.
    """
    "completed"

type CheckRunFilter is (LatestCheckRuns | AllCheckRuns)
  """
  Choose whether to include earlier check runs.
  """

primitive LatestCheckRuns
  """
  Select the latest check runs, the default on GitHub.
  """
  fun query_value(): String =>
    """
    Returns `latest` for the query string.
    """
    "latest"

primitive AllCheckRuns
  """
  Include earlier check runs.
  """
  fun query_value(): String =>
    """
    Returns `all` for the query string.
    """
    "all"

primitive GetCommitCheckRuns
  """
  Lists check runs for a Git reference. Public checks need no token.
  For private repositories use a fine-grained token with Checks read
  access or a classic personal access token with the `repo` scope.

  GitHub limits this list to the 1,000 most recent check suites for the
  reference. GitHub tracks commit statuses separately. You cannot
  determine whether you can merge a pull request from check runs alone.
  """
  fun apply(
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    check_name: String = "",
    status: (CheckRunStatus | None) = None,
    filter: (CheckRunFilter | None) = None,
    app_id: (I64 | None) = None)
    : Promise[(PaginatedList[CheckRun] | req.RequestError)]
  =>
    """
    Pass a commit SHA, branch or tag. To distinguish branches from
    tags, use full refs such as `refs/heads/main` or `refs/tags/0.16.0`.
    Pass slashes unescaped. Use a SHA to keep the target commit fixed
    across pages. An empty string, `.` or `..` for `owner`, `repo` or
    `git_ref` causes `InvalidURL`.

    Use `MakePerPage` to set the page size and `next_page` to fetch
    more checks. The page omits the total count. An empty `check_name`
    matches all names. Filter by `status` or `app_id` to narrow the list.
    GitHub defaults to `latest`. To include older runs, pass
    `where filter = AllCheckRuns`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      git_ref,
      creds,
      per_page,
      check_name,
      status,
      filter,
      app_id)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    check_name: String = "",
    status: (CheckRunStatus | None) = None,
    filter: (CheckRunFilter | None) = None,
    app_id: (I64 | None) = None)
    : Promise[(PaginatedList[CheckRun] | req.RequestError)]
  =>
    _CheckRuns(
      _CommitRefURL(base_url, owner, repo, git_ref),
      creds,
      per_page,
      check_name,
      status,
      filter,
      app_id)

primitive GetCheckSuiteRuns
  """
  List check runs in one check suite. Public checks need no token.
  For private repositories use a GitHub App token with read access to
  Checks or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    check_suite_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    check_name: String = "",
    status: (CheckRunStatus | None) = None,
    filter: (CheckRunFilter | None) = None)
    : Promise[(PaginatedList[CheckRun] | req.RequestError)]
  =>
    """
    Pass `CheckSuite.id` from `GetCommitCheckSuites` or the suite ID
    from `CheckRun.check_suite_id`. An empty string, `.` or `..` for
    `owner` or `repo` gives `InvalidURL`.

    Use `MakePerPage` to set the page size and `next_page` to fetch
    more checks. The page omits the total count. An empty `check_name`
    matches all names. Use `status` to filter by progress. If you omit
    `filter`, GitHub uses `latest`. Pass `where filter = AllCheckRuns`
    to include earlier runs.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      check_suite_id,
      creds,
      per_page,
      check_name,
      status,
      filter)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    check_suite_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    check_name: String = "",
    status: (CheckRunStatus | None) = None,
    filter: (CheckRunFilter | None) = None)
    : Promise[(PaginatedList[CheckRun] | req.RequestError)]
  =>
    _get(
      _RepositoryURL(base_url, owner, repo),
      check_suite_id,
      creds,
      per_page,
      check_name,
      status,
      filter)

  fun _get(
    repository_url: (String | req.InvalidURL),
    check_suite_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None),
    check_name: String,
    status: (CheckRunStatus | None),
    filter: (CheckRunFilter | None))
    : Promise[(PaginatedList[CheckRun] | req.RequestError)]
  =>
    let suite: (String | req.InvalidURL) =
      match \exhaustive\ repository_url
      | let url: String => url + "/check-suites/" + check_suite_id.string()
      | let e: req.InvalidURL => e
      end
    _CheckRuns(suite, creds, per_page, check_name, status, filter, None)

primitive _CheckRuns
  fun apply(
    parent_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None),
    check_name: String,
    status: (CheckRunStatus | None),
    filter: (CheckRunFilter | None),
    app_id: (I64 | None))
    : Promise[(PaginatedList[CheckRun] | req.RequestError)]
  =>
    match \exhaustive\ parent_url
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      if check_name != "" then params.push(("check_name", check_name)) end
      match status
      | let st: CheckRunStatus => params.push(("status", st.query_value()))
      end
      match filter
      | let f: CheckRunFilter => params.push(("filter", f.query_value()))
      end
      match app_id
      | let id: I64 => params.push(("app_id", id.string()))
      end
      let target: String = url + "/check-runs" + req.QueryParams(consume params)
      _NamedArrayPage[CheckRun]("check_runs", CheckRunJSONConverter)
        .fetch(target, creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[CheckRun] | req.RequestError)] .> apply(e)
    end
