use "json"
use "promises"
use req = "request"

class val PaginatedList[A: Any val]
  """
  A page of results from a paginated GitHub API endpoint. Use
  `prev_page()` and `next_page()` to fetch the adjacent pages. Each
  returns a Promise for the adjacent page, or None if the response for
  this page has no usable `Link` target for it.
  """
  let _creds: req.Credentials
  let _converter: _PageJSONConverter[A]
  let _prev_link: (String | None)
  let _next_link: (String | None)
  let results: Array[A] val

  new val _from_page(
    creds: req.Credentials,
    page_converter: _PageJSONConverter[A],
    results': Array[A] val,
    prev_link: (String | None),
    next_link: (String | None))
  =>
    _creds = creds
    _converter = page_converter
    results = results'
    _prev_link = prev_link
    _next_link = next_link

  fun prev_page()
    : (Promise[(PaginatedList[A] | req.RequestError)]
      | None)
  =>
    """
    Fetches the previous page, or returns None if the response for this page
    has no `Link` header, or its `Link` header does not parse or has no `prev`
    target, as on the first page. Each call that returns a Promise starts a new
    fetch.

    `prev_page()` requests the `prev` target exactly as the server sent it,
    with this page's `Credentials`. If those `Credentials` hold a token, the
    request sends the token to that target. `prev_page()` requests the target
    only if it meets the rules for request URLs in the `github_rest_api/request`
    package, such as
    `https://api.github.com/repositories/1/issues?page=2`.
    For any other target, such as a relative one, it opens no connection, and
    the Promise resolves to an `InvalidURL` error.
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
    Fetches the next page, or returns None if the response for this page
    has no `Link` header, or its `Link` header does not parse or has no `next`
    target, as on the last page. Each call that returns a Promise starts a new
    fetch.

    `next_page()` requests the `next` target exactly as the server sent it,
    with this page's `Credentials`. If those `Credentials` hold a token, the
    request sends the token to that target. `next_page()` requests the target
    only if it meets the rules for request URLs in the `github_rest_api/request`
    package, such as
    `https://api.github.com/repositories/1/issues?page=2`.
    For any other target, such as a relative one, it opens no connection, and
    the Promise resolves to an `InvalidURL` error.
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
    let r = PaginatedResultReceiver[A]._with_page_converter(p, _converter)
    req.LinkedJSONRequester(_creds, link, r)
    p

class val PaginatedListJSONConverter[A: Any val]
  """
  Converts a JSON array response with Link header pagination into
  a PaginatedList. Delegates individual item conversion to the
  wrapped JSONConverter. The item converter and the page's `prev_page()` and
  `next_page()` get the credentials passed to `apply`.
  """
  let _converter: req.JSONConverter[A]
  let _empty_page_creds: (req.Credentials | None)

  new val create(converter: req.JSONConverter[A]) =>
    _converter = converter
    _empty_page_creds = None

  new val _with_empty_page(
    converter: req.JSONConverter[A],
    empty_page_creds: (req.Credentials | None))
  =>
    _converter = converter
    _empty_page_creds = empty_page_creds

  fun val _failure(err: req.RequestError)
    : (PaginatedList[A] | req.RequestError)
  =>
    // Only endpoints that define 204 as an empty page supply credentials.
    match (_empty_page_creds, err)
    | (let creds: req.Credentials, let e: req.UnexpectedStatus)
      if e.status() == 204
    =>
      PaginatedList[A]._from_page(creds, this, [], None, None)
    else err
    end

  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : PaginatedList[A] ?
  =>
    """
    Converts JSON and Link header into a PaginatedList. `creds` are the
    credentials of the request that produced the response. `apply` passes them
    to the item converter, and the page's `prev_page()` and `next_page()` use
    them.
    """
    let entries = recover trn Array[A] end

    for i in json.as_array()?.values() do
      let e = _converter(JSONNav(i), creds)?
      entries.push(e)
    end

    (let prev, let next) =
      _ExtractPaginationLinks(link_header)

    PaginatedList[A]._from_page(
      creds,
      PaginatedListJSONConverter[A]._with_empty_page(
        _converter, _empty_page_creds),
      consume entries,
      prev,
      next)

actor PaginatedResultReceiver[A: Any val]
  """
  Receives the HTTP response for a paginated request and fulfills
  the associated Promise with a PaginatedList or RequestError.
  """
  let _p: Promise[(PaginatedList[A] | req.RequestError)]
  let _converter: _PageJSONConverter[A]

  new create(
    p: Promise[(PaginatedList[A] | req.RequestError)],
    c: PaginatedListJSONConverter[A])
  =>
    _p = p
    _converter = c

  new _with_page_converter(
    p: Promise[(PaginatedList[A] | req.RequestError)],
    c: _PageJSONConverter[A])
  =>
    _p = p
    _converter = c

  be success(json: JSONNav, link_header: String, creds: req.Credentials) =>
    """
    Converts `json` and `link_header` with `creds`, the credentials the
    requester sent the request with, and fulfills the Promise with the result,
    or with `ConversionFailed` if the converter raises.
    """
    try
      _p(_converter(json, link_header, creds)?)
    else
      _p(req.ConversionFailed)
    end

  be failure(err: req.RequestError) =>
    match _converter
    | let c: PaginatedListJSONConverter[A] => _p(c._failure(err))
    else _p(err)
    end

primitive _GetPaginatedList
  fun apply[A: Any val](
    url: String,
    converter: req.JSONConverter[A],
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[A] | req.RequestError)]
  =>
    let target_url =
      match \exhaustive\ per_page
      | let n: PerPage =>
        url + req.QueryParams([("per_page", n().string())])
      | None => url
      end
    let page_converter = PaginatedListJSONConverter[A](converter)
    let p = Promise[(PaginatedList[A] | req.RequestError)]
    let r = PaginatedResultReceiver[A](p, page_converter)
    req.LinkedJSONRequester(creds, target_url, r)
    p
