use "json"
use "promises"
use req = "request"

class val _NamedArrayPage[A: Any val] is _PageJSONConverter[A]
  let _field: String
  let _converter: req.JSONConverter[A]

  new val create(field: String, converter: req.JSONConverter[A]) =>
    _field = field
    _converter = converter

  fun val fetch(url: String, creds: req.Credentials)
    : Promise[(PaginatedList[A] | req.RequestError)]
  =>
    let p = Promise[(PaginatedList[A] | req.RequestError)]
    let r = PaginatedResultReceiver[A]._with_page_converter(p, this)
    req.LinkedJSONRequester(creds, url, r)
    p

  fun apply(json: JSONNav, link_header: String, creds: req.Credentials)
    : PaginatedList[A] ?
  =>
    let results = recover trn Array[A] end
    for item in json(_field).as_array()?.values() do
      results.push(_converter(JSONNav(item), creds)?)
    end
    (let prev, let next) = _ExtractPaginationLinks(link_header)
    PaginatedList[A]._from_page(
      creds,
      _NamedArrayPage[A](_field, _converter),
      consume results,
      prev,
      next)
