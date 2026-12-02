use http_client = "http_client"
use uri = "uri"

primitive _ConnectionOrigin
  """
  The origin of the connection a request actor opens for a URL with authority
  `auth`. The request actors always connect with TLS, whatever the URL's
  scheme, so the origin is always secure. Its host is the URL's host. Its port
  is the URL's port, or 443 when the URL names none.
  """
  fun apply(auth: uri.URIAuthority): http_client.Origin =>
    let port =
      match \exhaustive\ auth.port
      | let p: U16 => p.string()
      | None => "443"
      end
    http_client.Origin(true, auth.host, port)

primitive _MaxRedirects
  """
  Maximum number of redirect hops a request actor follows before failing.
  """
  fun apply(): USize => 5

primitive _ShouldFollowRedirect
  """
  Returns whether to follow a redirect with `status` for `method`: 301, 302,
  307, or 308 for GET, and 307 or 308 for other methods.
  """
  fun apply(method: http_client.Method, status: U16): Bool =>
    if method is http_client.GET then
      (status == 301) or (status == 302) or (status == 307) or (status == 308)
    else
      (status == 307) or (status == 308)
    end

class val _FollowRedirect
  """
  A validated same-origin redirect target and the remaining hop budget.
  """
  let url: String
  let remaining: USize

  new val create(url': String, remaining': USize) =>
    url = url'
    remaining = remaining'

class val _RedirectRefused
  """
  Failure returned when a redirect has an invalid `Location`, crosses origins,
  or exceeds the redirect hop limit.
  """
  let message: String

  new val create(message': String) =>
    message = message'

primitive _ResolveRedirect
  """
  Resolves `location` against `origin` and `request_path`. Checks that
  `location` contains no ASCII whitespace or control characters, that the
  resolved URI uses http or https with a non-empty host, stays on `origin`, and
  has no userinfo, and that `remaining_hops` is greater than zero. Returns
  `_FollowRedirect` with the resolved URL and decremented hop budget, or
  `_RedirectRefused`.
  """
  fun apply(
    origin: http_client.Origin,
    request_path: String,
    location: String,
    remaining_hops: USize)
    : (_FollowRedirect | _RedirectRefused)
  =>
    for b in location.values() do
      if (b <= 0x20) or (b == 0x7F) then
        return _RedirectRefused("Invalid redirect Location: " + location)
      end
    end
    let base =
      match \exhaustive\ uri.ParseURI(origin.string() + request_path)
      | let u: uri.URI val => u
      | let _: uri.URIParseError val =>
        return _RedirectRefused("Invalid redirect Location: " + location)
      end
    let reference =
      match \exhaustive\ uri.ParseURI(location)
      | let u: uri.URI val => u
      | let _: uri.URIParseError val =>
        return _RedirectRefused("Invalid redirect Location: " + location)
      end
    let resolved =
      match \exhaustive\ uri.ResolveURI(base, reference)
      | let u: uri.URI val => u
      | let _: uri.ResolveURIError val =>
        return _RedirectRefused("Invalid redirect Location: " + location)
      end
    match \exhaustive\ resolved.scheme
    | let s: String =>
      let lower = s.lower()
      if (lower != "http") and (lower != "https") then
        return _RedirectRefused("Invalid redirect Location: " + location)
      end
    | None =>
      return _RedirectRefused("Invalid redirect Location: " + location)
    end
    let auth =
      match \exhaustive\ resolved.authority
      | let a: uri.URIAuthority => a
      | None =>
        return _RedirectRefused("Invalid redirect Location: " + location)
      end
    let target = http_client.Origin.from_uri(resolved)
    if target.host.size() == 0 then
      return _RedirectRefused("Invalid redirect Location: " + location)
    end
    if target != origin then
      return _RedirectRefused(
        "Refused redirect to a different origin: " + target.string())
    end
    if not (auth.userinfo is None) then
      return _RedirectRefused("Invalid redirect Location: " + location)
    end
    if remaining_hops == 0 then
      return _RedirectRefused("Too many redirects")
    end
    _FollowRedirect(resolved.string(), remaining_hops - 1)
