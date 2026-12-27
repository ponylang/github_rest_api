use "json"
use "promises"
use req = "request"

type IssueSearchResultsOrError is
  (SearchResults[Issue] | req.RequestError)

primitive SearchIssues
  """
  Searches GitHub issues and pull requests using the given query
  string.
  """
  fun apply(
    query: String,
    creds: req.Credentials)
    : Promise[IssueSearchResultsOrError]
  =>
    """
    Searches issues matching the given query string. An issue can have
    `None` for `assignees` if GitHub omits the list or returns `null`.
    A malformed assignee fails conversion of the page.
    """
    _apply_at("https://api.github.com", query, creds)

  fun _apply_at(
    base_url: String,
    query: String,
    creds: req.Credentials)
    : Promise[IssueSearchResultsOrError]
  =>
    let p = Promise[IssueSearchResultsOrError]
    let sc =
      PaginatedSearchJSONConverter[Issue](IssueJSONConverter)
    let r = SearchResultReceiver[Issue](p, sc)

    let url =
      recover val
        base_url + "/search/issues" +
          req.QueryParams(
            recover val [("q", query)] end)
      end

    req.LinkedJSONRequester(creds, url, r)

    p

class val SearchResults[A: Any val]
  """
  A page of search results from the GitHub search API. Contains
  the total match count, an incomplete-results flag, and the items
  for this page. Use `prev_page()` and `next_page()` to fetch the
  adjacent pages. Each returns a Promise for the adjacent page, or None
  if the response for this page has no usable `Link` target for it.
  """
  let _creds: req.Credentials
  let _converter: PaginatedSearchJSONConverter[A]
  let _prev_link: (String | None)
  let _next_link: (String | None)
  let total_count: I64
  let incomplete_results: Bool
  let items: Array[A] val

  new val _create(
    creds: req.Credentials,
    converter: req.JSONConverter[A],
    total_count': I64,
    incomplete_results': Bool,
    items': Array[A] val,
    prev_link: (String | None) = None,
    next_link: (String | None) = None)
  =>
    _creds = creds
    _converter = PaginatedSearchJSONConverter[A](converter)
    total_count = total_count'
    incomplete_results = incomplete_results'
    items = items'
    _prev_link = prev_link
    _next_link = next_link

  fun prev_page()
    : (Promise[(SearchResults[A] | req.RequestError)]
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
    `https://api.github.com/search/issues?q=bug&page=2`.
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
    : (Promise[(SearchResults[A] | req.RequestError)]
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
    `https://api.github.com/search/issues?q=bug&page=2`.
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
    : Promise[(SearchResults[A] | req.RequestError)]
  =>
    let p =
      Promise[(SearchResults[A] | req.RequestError)]
    let r = SearchResultReceiver[A](p, _converter)
    req.LinkedJSONRequester(_creds, link, r)
    p

class val PaginatedSearchJSONConverter[A: Any val]
  """
  Converts a JSON search response (with `total_count`,
  `incomplete_results`, and `items` fields) plus Link header pagination into
  SearchResults. The item converter and the `prev_page()` and `next_page()` of
  the `SearchResults` get the credentials passed to `apply`.
  """
  let _converter: req.JSONConverter[A]

  new val create(converter: req.JSONConverter[A]) =>
    _converter = converter

  fun apply(
    json: JSONNav,
    link_header: String,
    creds: req.Credentials)
    : SearchResults[A] ?
  =>
    """
    Converts a JSON search response into SearchResults. `creds` are the
    credentials of the request that produced the response. `apply` passes them
    to the item converter, and the `prev_page()` and `next_page()` of the
    returned `SearchResults` use them.
    """
    let total_count = json("total_count").as_i64()?
    let incomplete =
      json("incomplete_results").as_bool()?

    let items = recover trn Array[A] end
    for i in json("items").as_array()?.values() do
      let item = _converter(JSONNav(i), creds)?
      items.push(item)
    end

    (let prev, let next) =
      _ExtractPaginationLinks(link_header)

    SearchResults[A]._create(
      creds,
      _converter,
      total_count,
      incomplete,
      consume items,
      prev,
      next)

actor SearchResultReceiver[A: Any val]
  """
  Receives the HTTP response for a search request and fulfills
  the associated Promise with SearchResults or RequestError.
  """
  let _p: Promise[(SearchResults[A] | req.RequestError)]
  let _converter: PaginatedSearchJSONConverter[A]

  new create(
    p: Promise[(SearchResults[A] | req.RequestError)],
    c: PaginatedSearchJSONConverter[A])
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
    _p(err)
