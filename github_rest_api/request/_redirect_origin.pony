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

primitive _CrossOriginRedirect
  """
  Returns the origin of `location` when it differs from `origin`, and None
  otherwise. Two origins are the same when their scheme, host, and port match.
  Returns None when `location` has no authority or doesn't parse.
  """
  fun apply(origin: http_client.Origin, location: String)
    : (http_client.Origin | None)
  =>
    match \exhaustive\ uri.ParseURI(location)
    | let parsed: uri.URI val =>
      match \exhaustive\ parsed.authority
      | let _: uri.URIAuthority =>
        let target = http_client.Origin.from_uri(parsed)
        if target != origin then target end
      | None => None
      end
    | let _: uri.URIParseError val => None
    end
