use "json"
use "promises"
use req = "request"

class val CheckRunAnnotation
  """
  One diagnostic from a check run. GitHub can return null for the
  columns, level, title, message and raw details. These values map to `None`.
  """
  let path: String
  let start_line: I64
  let end_line: I64
  let start_column: (I64 | None)
  let end_column: (I64 | None)
  let annotation_level: (String | None)
  let title: (String | None)
  let message: (String | None)
  let raw_details: (String | None)
  let blob_href: String

  new val create(
    path': String,
    start_line': I64,
    end_line': I64,
    start_column': (I64 | None),
    end_column': (I64 | None),
    annotation_level': (String | None),
    title': (String | None),
    message': (String | None),
    raw_details': (String | None),
    blob_href': String)
  =>
    """
    Use `None` for null values.
    """
    path = path'
    start_line = start_line'
    end_line = end_line'
    start_column = start_column'
    end_column = end_column'
    annotation_level = annotation_level'
    title = title'
    message = message'
    raw_details = raw_details'
    blob_href = blob_href'

primitive CheckRunAnnotationJSONConverter
  is req.JSONConverter[CheckRunAnnotation]
  """
  Convert one annotation from the GitHub Checks API.
  """
  fun apply(json: JSONNav, creds: req.Credentials): CheckRunAnnotation ? =>
    """
    Require all keys, even when their values are null.
    """
    CheckRunAnnotation(
      json("path").as_string()?,
      json("start_line").as_i64()?,
      json("end_line").as_i64()?,
      _column(json("start_column"))?,
      _column(json("end_column"))?,
      JSONNavUtil.string_or_none(json("annotation_level"))?,
      JSONNavUtil.string_or_none(json("title"))?,
      JSONNavUtil.string_or_none(json("message"))?,
      JSONNavUtil.string_or_none(json("raw_details"))?,
      json("blob_href").as_string()?)

  fun _column(nav: JSONNav): (I64 | None) ? =>
    if nav.json() is None then None else nav.as_i64()? end

primitive GetCheckRunAnnotations
  """
  List diagnostics for a check run. Public checks need no token.
  For private repositories use a fine-grained token with Checks read
  access or a classic personal access token with the `repo` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    check_run_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
  =>
    """
    Pass a check run ID from `GetCommitCheckRuns`. Use `MakePerPage` to
    set the page size. An empty string, `.` or `..` for `owner` or `repo`
    gives `InvalidURL`. A 404 gives `UnexpectedStatus`.
    """
    _apply_at(
      "https://api.github.com", owner, repo, check_run_id, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    check_run_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), check_run_id, creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    check_run_id: I64,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String =
        url + "/check-runs/" + check_run_id.string() + "/annotations"
      _GetPaginatedList[CheckRunAnnotation](
        target, CheckRunAnnotationJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
        .> apply(e)
    end
