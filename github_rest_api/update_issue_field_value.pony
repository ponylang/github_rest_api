use ct = "constrained_types"
use "json"
use "promises"
use req = "request"

primitive IssueFieldFloatValidator is ct.Validator[F64]
  """
  Require a finite floating-point value for a numeric issue field.
  """
  fun apply(value: F64): ct.ValidationResult =>
    """
    Accept finite numbers. Reject NaN and either infinity.
    """
    if value.finite() then
      ct.ValidationSuccess
    else
      recover val
        ct.ValidationFailure("An issue field number must be finite")
      end
    end

type IssueFieldFloat is ct.Constrained[F64, IssueFieldFloatValidator]
  """
  A finite floating-point number for an issue field. Use `MakeIssueFieldFloat`
  to construct one. You can pass integers directly as `I64`.
  """

type MakeIssueFieldFloat is ct.MakeConstrained[F64, IssueFieldFloatValidator]
  """
  Return an `IssueFieldFloat` for a finite `F64` or a `ValidationFailure`.
  """

type IssueFieldInput is (String | I64 | IssueFieldFloat | Array[String] val)
  """
  Supply text, an ISO 8601 date string, a single option name, a number or
  an array of option names for a multi-select field. For a single-select
  field, use the option name even though GitHub returns the option ID
  in `IssueFieldValue.value`.
  """

type IssueFieldValuesOrError is (Array[IssueFieldValue] val | req.RequestError)
  """
  All field values that GitHub returned after the change, in response
  order, or a request error. A null or malformed entry or a null `value`
  causes `ConversionFailed` for the whole list.
  """

primitive UpdateIssueFieldValue
  """
  Set one issue field with GitHub's add operation. The request always
  contains one assignment. An empty list of assignments would clear
  every field on the issue.

  You need push access to the repository. A fine-grained token needs
  write access to Issues or Pull requests. GitHub sends notifications.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    field_id: I64,
    value: IssueFieldInput,
    creds: req.Credentials)
    : Promise[IssueFieldValuesOrError]
  =>
    """
    Pass the issue number and the numeric field ID. Use
    `GetOrganizationIssueFields` to find an organization's field IDs
    and choices. GitHub checks whether the field accepts the value.

    An empty string, `.` or `..` for `owner` or `repo` gives `InvalidURL`.
    Check the current values before retrying a failed request. GitHub
    can apply a change even if the response fails to convert.
    """
    _apply_at(
      "https://api.github.com", owner, repo, number, field_id, value, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    field_id: I64,
    value: IssueFieldInput,
    creds: req.Credentials)
    : Promise[IssueFieldValuesOrError]
  =>
    _send(_RepositoryURL(base_url, owner, repo), number, field_id, value, creds)

  fun _send(
    repository_url: (String | req.InvalidURL),
    number: I64,
    field_id: I64,
    value: IssueFieldInput,
    creds: req.Credentials)
    : Promise[IssueFieldValuesOrError]
  =>
    let p = Promise[IssueFieldValuesOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String =
        url + "/issues/" + number.string() + "/issue-field-values"
      let input: JSONValue =
        match \exhaustive\ value
        | let scalar: (String | I64) => scalar
        | let decimal: IssueFieldFloat => decimal()
        | let choices: Array[String] val => _StringArrayJSON(choices)
        end
      let entry = JSONObject.update("field_id", field_id).update("value", input)
      let body: String =
        JSONObject.update("issue_field_values", JSONArray.push(entry)).print()
      let r =
        req.ResultReceiver[Array[IssueFieldValue] val](p, _FieldValuesJSON)
      req.JSONRequester.post_ok(creds, target, body, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _FieldValuesJSON is req.JSONConverter[Array[IssueFieldValue] val]
  fun apply(json: JSONNav, creds: req.Credentials): Array[IssueFieldValue] val ?
  =>
    let values = recover trn Array[IssueFieldValue] end
    for item in json.as_array()?.values() do
      values.push(IssueFieldValueJSONConverter(JSONNav(item), creds)?)
    end
    consume values
