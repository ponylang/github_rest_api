use "json"
use "promises"
use req = "request"

class val IssueFieldOption
  """
  A selected option in a single-select or multi-select issue field.
  """
  let id: I64
  let name: String
  let color: String

  new val create(id': I64, name': String, color': String) =>
    """
    Supply the option ID, display name and color from GitHub.
    """
    id = id'
    name = name'
    color = color'

class val IssueFieldValue
  """
  A field value assigned to an issue. `issue_field_id` identifies the
  field. GitHub can omit `issue_field_name`.

  Use `data_type` to interpret `value`. Text and dates use strings.
  Numbers can be integers or floating-point values. For a single-select
  field, `value` holds the option ID. Use `single_select_option` for the
  display name and color. For a multi-select field, use
  `multi_select_options` for the individual options.

  An option or option list is `None` if GitHub omits it or returns `null`.
  An empty list means GitHub returned an array with no options.
  """
  let issue_field_id: I64
  let node_id: String
  let data_type: String
  let value: (String | I64 | F64)
  let issue_field_name: (String | None)
  let single_select_option: (IssueFieldOption | None)
  let multi_select_options: (Array[IssueFieldOption] val | None)

  new val create(
    issue_field_id': I64,
    node_id': String,
    data_type': String,
    value': (String | I64 | F64),
    issue_field_name': (String | None) = None,
    single_select_option': (IssueFieldOption | None) = None,
    multi_select_options': (Array[IssueFieldOption] val | None) = None)
  =>
    """
    Supply the field ID, the value's node ID, the data type and the value.
    Include the field name and selected options when available.
    """
    issue_field_id = issue_field_id'
    node_id = node_id'
    data_type = data_type'
    value = value'
    issue_field_name = issue_field_name'
    single_select_option = single_select_option'
    multi_select_options = multi_select_options'

primitive IssueFieldOptionJSONConverter is req.JSONConverter[IssueFieldOption]
  """
  Convert an option from an issue field value.
  """
  fun apply(json: JSONNav, creds: req.Credentials): IssueFieldOption ? =>
    """
    Require an integer `id` and strings for `name` and `color`.
    """
    IssueFieldOption(
      json("id").as_i64()?,
      json("name").as_string()?,
      json("color").as_string()?)

primitive IssueFieldValueJSONConverter is req.JSONConverter[IssueFieldValue]
  """
  Convert a field value and its selected options.
  """
  fun apply(json: JSONNav, creds: req.Credentials): IssueFieldValue ? =>
    """
    Require a string or number for `value`. Preserve the `data_type` string
    without checking it against the value. If present, `issue_field_name`
    must be a string. A malformed option fails conversion.
    """
    let value =
      match json("value").json()
      | let v: (String | I64 | F64) => v
      else error
      end
    let name = json("issue_field_name")
    let single = json("single_select_option")
    let multi = json("multi_select_options")
    let options: (Array[IssueFieldOption] val | None) =
      if not _JSONAbsentOrNull(multi) then
        let result = recover trn Array[IssueFieldOption] end
        for item in multi.as_array()?.values() do
          result.push(IssueFieldOptionJSONConverter(JSONNav(item), creds)?)
        end
        consume result
      end
    IssueFieldValue(
      json("issue_field_id").as_i64()?,
      json("node_id").as_string()?,
      json("data_type").as_string()?,
      value,
      if name.json() isnt JSONNotFound then name.as_string()? end,
      if not _JSONAbsentOrNull(single) then
        IssueFieldOptionJSONConverter(single, creds)?
      end,
      options)

primitive GetIssueFieldValues
  """
  List the field values assigned to an issue. Public data needs no token.
  A fine-grained token needs read access to Issues.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
  =>
    """
    Pass the issue number. An empty string, `.` or `..` for `owner` or
    `repo` gives `InvalidURL`. Use `MakePerPage` to request a page size.
    GitHub can return more values than requested. Follow `next_page`
    while a link is available.

    A malformed field or a null `value` causes `ConversionFailed` for
    the whole page. See `IssueFieldValue` for the supported values.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), number, creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String =
        url + "/issues/" + number.string() + "/issue-field-values"
      _GetPaginatedList[IssueFieldValue](
        target, IssueFieldValueJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[IssueFieldValue] | req.RequestError)] .> apply(e)
    end
