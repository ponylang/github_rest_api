use "json"
use "promises"
use req = "request"

class val PaginatedList[A: Any val]
  """
  A page of results from a paginated GitHub API endpoint. Use
  `prev_page()` and `next_page()` to navigate between pages; each
  returns a Promise for the adjacent page, or None if no such page
  exists.
  """
  let _creds: req.Credentials
  let _converter: PaginatedListJSONConverter[A]
  let _prev_link: (String | None)
  let _next_link: (String | None)
  let results: Array[A] val

  new val _from_array(
    creds: req.Credentials,
    converter: req.JSONConverter[A],
    results': Array[A] val,
    prev_link: (String | None) = None,
    next_link: (String | None) = None)
  =>
    _creds = creds
    _converter =
      PaginatedListJSONConverter[A](_creds, converter)
    results = results'
    _prev_link = prev_link
    _next_link = next_link

  fun prev_page()
    : (Promise[(PaginatedList[A] | req.RequestError)]
      | None)
  =>
    """
    Fetches the previous page, or returns None if on the first
    page.
    """
    match \exhaustive\ _prev_link
    | let prev: String =>
      _retrieve_link(prev)
    | None =>
      None
    end

  fun next_page()
    : (Promise[(PaginatedList[A] | req.RequestError)]
      | None)
  =>
    """
    Fetches the next page, or returns None if on the last page.
    """
    match \exhaustive\ _next_link
    | let next: String =>
      _retrieve_link(next)
    | None =>
      None
    end

  fun _retrieve_link(
    link: String)
    : Promise[(PaginatedList[A] | req.RequestError)]
  =>
    let p =
      Promise[(PaginatedList[A] | req.RequestError)]
    let r =
      PaginatedResultReceiver[A](_creds, p, _converter)
    req.LinkedJSONRequester(_creds, link, r)
    p

class val PaginatedListJSONConverter[A: Any val]
  """
  Converts a JSON array response with Link header pagination into
  a PaginatedList. Delegates individual item conversion to the
  wrapped JSONConverter.
  """
  let _creds: req.Credentials
  let _converter: req.JSONConverter[A]

  new val create(
    creds: req.Credentials,
    converter: req.JSONConverter[A])
  =>
    _creds = creds
    _converter = converter

  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : PaginatedList[A] ?
  =>
    """
    Converts JSON and Link header into a PaginatedList.
    """
    let entries = recover trn Array[A] end

    for i in json.as_array()?.values() do
      let e = _converter(JSONNav(i), creds)?
      entries.push(e)
    end

    (let prev, let next) =
      _ExtractPaginationLinks(link_header)

    PaginatedList[A]._from_array(
      _creds,
      _converter,
      consume entries,
      prev,
      next)

actor PaginatedResultReceiver[A: Any val]
  """
  Receives the HTTP response for a paginated request and fulfills
  the associated Promise with a PaginatedList or RequestError.
  """
  let _creds: req.Credentials
  let _p: Promise[(PaginatedList[A] | req.RequestError)]
  let _converter: PaginatedListJSONConverter[A]

  new create(
    creds: req.Credentials,
    p: Promise[(PaginatedList[A] | req.RequestError)],
    c: PaginatedListJSONConverter[A])
  =>
    _creds = creds
    _p = p
    _converter = c

  be success(json: JSONNav, link_header: String) =>
    try
      _p(_converter(json, link_header, _creds)?)
    else
      let m =
        recover val
          "Unable to convert json for " +
            req.JSONTypeString(json)
        end

      _p(req.RequestError(where message' = m))
    end

  be failure(
    status: U16,
    response_body: String,
    message: String)
  =>
    _p(req.RequestError(status, response_body, message))
