use "json"
use "promises"
use req = "request"

type OrganizationIssueFieldsOrError is
  (Array[OrganizationIssueField] val | req.RequestError)
  """
  All issue fields for the organization in response order or a request error.
  """

class val OrganizationIssueFieldOption
  """
  A choice for a single-select or multi-select field. GitHub can omit
  the color and ordering priority. The priority describes the position
  of the choice, independent of the order in the response.
  """
  let id: I64
  let name: String
  let description: (String | None)
  let color: (String | None)
  let priority: (I64 | None)
  let created_at: (String | None)
  let updated_at: (String | None)

  new val create(
    id': I64,
    name': String,
    description': (String | None) = None,
    color': (String | None) = None,
    priority': (I64 | None) = None,
    created_at': (String | None) = None,
    updated_at': (String | None) = None)
  =>
    """
    Leave `priority` as `None` when the ordering priority is unknown.
    The position of a choice in the response can differ from its priority.
    """
    id = id'
    name = name'
    description = description'
    color = color'
    priority = priority'
    created_at = created_at'
    updated_at = updated_at'

class val OrganizationIssueField
  """
  An issue field defined by an organization. Use `id` to match the
  `issue_field_id` of an `IssueFieldValue`. The field definition does
  not tell you which issues have a value or which repositories can
  use the field.

  `options` is `None` when GitHub omits it or sends `null`. An empty
  array means GitHub returned an empty list. Options keep their order
  in the response, which can differ from priority order.
  """
  let id: I64
  let node_id: String
  let name: String
  let data_type: String
  let description: (String | None)
  let visibility: (String | None)
  let created_at: (String | None)
  let updated_at: (String | None)
  let options: (Array[OrganizationIssueFieldOption] val | None)

  new val create(
    id': I64,
    node_id': String,
    name': String,
    data_type': String,
    description': (String | None) = None,
    visibility': (String | None) = None,
    created_at': (String | None) = None,
    updated_at': (String | None) = None,
    options': (Array[OrganizationIssueFieldOption] val | None) = None)
  =>
    """
    Pass `None` when GitHub omits `options` or returns `null`. Pass an
    empty array when GitHub returns an empty list.
    """
    id = id'
    node_id = node_id'
    name = name'
    data_type = data_type'
    description = description'
    visibility = visibility'
    created_at = created_at'
    updated_at = updated_at'
    options = options'

primitive OrganizationIssueFieldOptionJSONConverter
  is req.JSONConverter[OrganizationIssueFieldOption]
  """
  Convert an available choice. Only `id` and `name` are required.
  """
  fun apply(json: JSONNav, creds: req.Credentials)
    : OrganizationIssueFieldOption ?
  =>
    """
    Require an integer `id` and a string `name`. GitHub can omit any
    other property. Only `description`, `color` and `priority` can be null.
    """
    let priority = json("priority")
    OrganizationIssueFieldOption(
      json("id").as_i64()?,
      json("name").as_string()?,
      _FieldString(json("description"), true)?,
      _FieldString(json("color"), true)?,
      if not _JSONAbsentOrNull(priority) then priority.as_i64()? end,
      _FieldString(json("created_at"))?,
      _FieldString(json("updated_at"))?)

primitive OrganizationIssueFieldJSONConverter
  is req.JSONConverter[OrganizationIssueField]
  """
  Convert an organization field. Preserve unfamiliar data types and
  visibility values. A malformed choice fails the field conversion.
  """
  fun apply(json: JSONNav, creds: req.Credentials): OrganizationIssueField ? =>
    """
    Require an integer `id` and strings for `node_id`, `name` and
    `data_type`. GitHub can omit the remaining properties. Only
    `description` and `options` can be null.
    """
    let choices = json("options")
    let options: (Array[OrganizationIssueFieldOption] val | None) =
      if not _JSONAbsentOrNull(choices) then
        let result = recover trn Array[OrganizationIssueFieldOption] end
        for item in choices.as_array()?.values() do
          result.push(OrganizationIssueFieldOptionJSONConverter(
            JSONNav(item), creds)?)
        end
        consume result
      end
    OrganizationIssueField(
      json("id").as_i64()?,
      json("node_id").as_string()?,
      json("name").as_string()?,
      json("data_type").as_string()?,
      _FieldString(json("description"), true)?,
      _FieldString(json("visibility"))?,
      _FieldString(json("created_at"))?,
      _FieldString(json("updated_at"))?,
      options)

primitive _FieldString
  fun apply(nav: JSONNav, nullable: Bool = false): (String | None) ? =>
    if nav.json() is JSONNotFound then return None end
    if nullable then JSONNavUtil.string_or_none(nav)? else nav.as_string()? end

primitive GetOrganizationIssueFields
  """
  List the issue fields defined by an organization. A fine-grained token
  needs read access to Issue Fields for the organization. A classic
  personal access token or OAuth app token needs `read:org`.
  """
  fun apply(org: String, creds: req.Credentials)
    : Promise[OrganizationIssueFieldsOrError]
  =>
    """
    Supply the organization login. An empty string, `.` or `..` gives
    `InvalidURL`. The result contains all fields in response order.
    A null or malformed entry causes `ConversionFailed` for the whole
    list. An empty list gives an empty array.
    """
    _apply_at("https://api.github.com", org, creds)

  fun _apply_at(base_url: String, org: String, creds: req.Credentials)
    : Promise[OrganizationIssueFieldsOrError]
  =>
    let p = Promise[OrganizationIssueFieldsOrError]
    match \exhaustive\ _ExpandTemplateSegment(
      base_url + "/orgs{/org}/issue-fields",
      "org",
      "Organization",
      org,
      "Expected an organization in the URL")
    | let url: String =>
      let receiver =
        req.ResultReceiver[Array[OrganizationIssueField] val](
          p, _OrganizationIssueFieldsJSON)
      req.JSONRequester.get(creds, url, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _OrganizationIssueFieldsJSON
  is req.JSONConverter[Array[OrganizationIssueField] val]
  fun apply(json: JSONNav, creds: req.Credentials)
    : Array[OrganizationIssueField] val ?
  =>
    let result = recover trn Array[OrganizationIssueField] end
    for item in json.as_array()?.values() do
      result.push(OrganizationIssueFieldJSONConverter(JSONNav(item), creds)?)
    end
    consume result
