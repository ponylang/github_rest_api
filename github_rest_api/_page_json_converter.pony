use "json"
use req = "request"

interface val _PageJSONConverter[A: Any val]
  """
  Builds one page of a `PaginatedList` from a response and its `Link` header.
  The page converts the responses to its `prev_page()` and `next_page()` with
  the converter passed to `PaginatedList._from_page`, so that converter must
  read the items from where every page's response holds them, such as a
  top-level array or a commit's `files` field.
  """
  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : PaginatedList[A] ?
