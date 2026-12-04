use "json"

primitive _JSONAbsentOrNull
  """
  Returns true when navigation found no value or found `null`.
  """
  fun apply(json: JSONNav): Bool =>
    match json.json()
    | JSONNotFound => true
    | None => true
    else
      false
    end
