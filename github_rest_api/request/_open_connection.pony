use http_client = "http_client"
use uri = "uri"

class val _RequestTarget
  """
  The request path (path and optional query) and connection origin parsed from
  a request URL with a non-empty host.
  """
  let request_path: String
  let origin: http_client.Origin

  new val create(request_path': String, origin': http_client.Origin) =>
    request_path = request_path'
    origin = origin'

class val _InvalidRequestURL
  """
  Failure for a request URL that a request actor cannot use. `message` is the
  text that the actor reports to its receiver.
  """
  let message: String

  new val create(message': String) =>
    message = message'

primitive _HasControlOrWhitespace
  """
  Returns whether `s` contains any ASCII control byte (`0x00` through `0x1F`,
  or `0x7F`) or ASCII space (`0x20`).
  """
  fun apply(s: String): Bool =>
    for b in s.values() do
      if (b <= 0x20) or (b == 0x7F) then
        return true
      end
    end
    false

primitive _HideUserinfo
  """
  Returns `url` with the userinfo in its authority replaced by `***`, so that
  an error message that repeats the URL does not repeat any credentials in it.
  The authority starts after the first `//` and ends at the first `/`, `?`, or
  `#` after that; the userinfo ends at the last `@` in the authority. Returns
  `url` unchanged when it has no `//` or no `@` in the authority. `url` need not
  be a valid URL.
  """
  fun apply(url: String): String =>
    let start =
      try
        url.find("//")?.usize() + 2
      else
        return url
      end
    var last_at: (USize | None) = None
    var i = start
    while i < url.size() do
      let b = try url(i)? else 0 end
      if (b == '/') or (b == '?') or (b == '#') then
        break
      elseif b == '@' then
        last_at = i
      end
      i = i + 1
    end
    match \exhaustive\ last_at
    | let at: USize =>
      url.substring(0, start.isize()) + "***" + url.substring(at.isize())
    | None =>
      url
    end

class _OpenedConnection
  """
  An opened TLS HTTP client connection paired with its request path and
  connection origin.
  """
  let http: http_client.HTTPClientConnection
  let request_path: String
  let origin: http_client.Origin

  new create(
    http': http_client.HTTPClientConnection,
    request_path': String,
    origin': http_client.Origin)
  =>
    http = http'
    request_path = request_path'
    origin = origin'

primitive _ParseRequestURL
  """
  Parses `url` into its request path (normalizing an empty path to "/" and
  keeping any query string) and TLS connection origin, defaulting the port to
  443. Rejects URLs that contain ASCII whitespace or control characters, do not
  parse, do not have the `https` scheme (compared without case), have userinfo,
  or have no host. The failure message repeats `url`, with any userinfo replaced
  by `***`, whatever the reason for the failure.
  """
  fun apply(url: String): (_RequestTarget | _InvalidRequestURL) =>
    let shown = _HideUserinfo(url)
    if _HasControlOrWhitespace(url) then
      return _InvalidRequestURL("Unable to parse URL: " + shown)
    end
    match \exhaustive\ uri.ParseURI(url)
    | let parsed: uri.URI val =>
      match \exhaustive\ parsed.scheme
      | let s: String =>
        if s.lower() != "https" then
          return _InvalidRequestURL("Unable to parse URL: " + shown)
        end
      | None =>
        return _InvalidRequestURL("Unable to parse URL: " + shown)
      end
      match \exhaustive\ parsed.authority
      | let auth: uri.URIAuthority =>
        if not (auth.userinfo is None) then
          return _InvalidRequestURL("Unable to parse URL: " + shown)
        end
        let origin = _ConnectionOrigin(auth)
        if origin.host.size() == 0 then
          return _InvalidRequestURL("Unable to parse URL: " + shown)
        end
        let path = if parsed.path.size() == 0 then "/" else parsed.path end
        let request_path =
          match \exhaustive\ parsed.query
          | let q: String => path + "?" + q
          | None => path
          end
        _RequestTarget(request_path, origin)
      | None =>
        _InvalidRequestURL("Unable to parse URL: " + shown)
      end
    | let _: uri.URIParseError val =>
      _InvalidRequestURL("Unable to parse URL: " + shown)
    end

primitive _OpenConnection
  """
  Parses `url` and opens a TLS `HTTPClientConnection` for `client`, using the
  SSL context from `creds`.
  """
  fun apply(
    creds: Credentials,
    url: String,
    client: http_client.HTTPClientConnectionActor ref)
    : (_OpenedConnection | _InvalidRequestURL)
  =>
    match \exhaustive\ _ParseRequestURL(url)
    | let target: _RequestTarget =>
      let config = http_client.ClientConnectionConfig
      let http =
        http_client.HTTPClientConnection.ssl(
          creds.auth,
          creds._resolved_ssl_ctx(),
          target.origin.host,
          target.origin.port,
          client,
          config)
      _OpenedConnection(http, target.request_path, target.origin)
    | let err: _InvalidRequestURL =>
      err
    end
