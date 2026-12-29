use "json"
use "promises"
use req = "request"

class val CheckSuite
  """
  A group of check runs for a commit. Pass `id` to `GetCheckSuiteRuns`
  to list the runs. To include earlier runs, pass
  `where filter = AllCheckRuns` to `GetCheckSuiteRuns`.

  GitHub can return null for the branch, status, conclusion, suite URL,
  timestamps and app. These values map to `None`. GitHub can add new
  status and conclusion strings. The model omits the embedded repository,
  commit, pull requests, push details and rerun flags.
  """
  let id: I64
  let head_sha: String
  let head_branch: (String | None)
  let status: (String | None)
  let conclusion: (String | None)
  let url: (String | None)
  let check_runs_url: String
  let latest_check_runs_count: I64
  let created_at: (String | None)
  let updated_at: (String | None)
  let app_id: (I64 | None)

  new val create(
    id': I64,
    head_sha': String,
    head_branch': (String | None),
    status': (String | None),
    conclusion': (String | None),
    url': (String | None),
    check_runs_url': String,
    latest_check_runs_count': I64,
    created_at': (String | None),
    updated_at': (String | None),
    app_id': (I64 | None))
  =>
    """
    Use `None` for unavailable values.
    """
    id = id'
    head_sha = head_sha'
    head_branch = head_branch'
    status = status'
    conclusion = conclusion'
    url = url'
    check_runs_url = check_runs_url'
    latest_check_runs_count = latest_check_runs_count'
    created_at = created_at'
    updated_at = updated_at'
    app_id = app_id'

primitive CheckSuiteJSONConverter is req.JSONConverter[CheckSuite]
  """
  Convert one check suite from the GitHub Checks API.
  """
  fun apply(json: JSONNav, creds: req.Credentials): CheckSuite ? =>
    """
    All keys for the fields must be present, even for null values.
    A non-null `app` must contain an integer `id` for `app_id`.
    """
    let app = json("app")
    CheckSuite(
      json("id").as_i64()?,
      json("head_sha").as_string()?,
      JSONNavUtil.string_or_none(json("head_branch"))?,
      JSONNavUtil.string_or_none(json("status"))?,
      JSONNavUtil.string_or_none(json("conclusion"))?,
      JSONNavUtil.string_or_none(json("url"))?,
      json("check_runs_url").as_string()?,
      json("latest_check_runs_count").as_i64()?,
      JSONNavUtil.string_or_none(json("created_at"))?,
      JSONNavUtil.string_or_none(json("updated_at"))?,
      if app.json() is None then None else app("id").as_i64()? end)

primitive GetCommitCheckSuites
  """
  List check suites for a Git reference. Public suites need no token.
  For private repositories use a GitHub App token with read access to
  Checks or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    check_name: String = "",
    app_id: (I64 | None) = None)
    : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
  =>
    """
    Pass a commit SHA, branch or tag. Pass slashes unescaped. Use a SHA
    to keep the commit fixed across pages. An empty string, `.` or `..`
    for `owner`, `repo` or `git_ref` gives `InvalidURL`.

    Use `MakePerPage` to set the page size and `next_page` to fetch
    more suites. The page omits the total count. Use `app_id` to select
    a GitHub App. An empty `check_name` omits the name filter. GitHub
    can return no suites for a name even when a run has that name.
    Use `GetCommitCheckRuns` to find runs by name.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      git_ref,
      creds,
      per_page,
      check_name,
      app_id)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    check_name: String = "",
    app_id: (I64 | None) = None)
    : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
  =>
    _get(
      _CommitRefURL(base_url, owner, repo, git_ref),
      creds,
      per_page,
      check_name,
      app_id)

  fun _get(
    commit_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None),
    check_name: String,
    app_id: (I64 | None))
    : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
  =>
    match \exhaustive\ commit_url
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      if check_name != "" then params.push(("check_name", check_name)) end
      match app_id
      | let id: I64 => params.push(("app_id", id.string()))
      end
      let target: String =
        url + "/check-suites" + req.QueryParams(consume params)
      _NamedArrayPage[CheckSuite]("check_suites", CheckSuiteJSONConverter)
        .fetch(target, creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[CheckSuite] | req.RequestError)] .> apply(e)
    end
