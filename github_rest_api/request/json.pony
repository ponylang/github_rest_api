use "json"

interface val JSONConverter[A: Any #share]
  """
  Builds a value of type `A` from a GitHub API JSON response. Each model has
  a converter, such as `RepositoryJSONConverter`, and the operations use them
  to turn a response body into a model.
  """
  fun apply(json: JSONNav, creds: Credentials): A ?
    """
    Returns the value built from `json`. `creds` are the credentials of the
    request that produced the response. A model that makes further requests
    keeps them for those requests.

    Raises an error when `json` lacks a field the value needs or a field has
    the wrong JSON type. When the converter an operation uses raises, the
    request fails with a `RequestError` whose `status` is `0`.
    """

primitive JSONTypeString
  """Convert a JSONNav's value to its JSON string representation for error messages."""
  fun apply(json: JSONNav): String =>
    match \exhaustive\ json.json()
    | let o: JSONObject => o.print()
    | let a: JSONArray => a.print()
    | let s: String => s
    | let i: I64 => i.string()
    | let f: F64 => f.string()
    | let b: Bool => b.string()
    | None => "null"
    | JSONNotFound => "JSONNotFound"
    end
