use ct = "constrained_types"
use http_client = "http_client"
use "net"
use uri = "uri"

class val _RequestTarget
  """
  The request path (path and optional query) and connection origin parsed from
  a request URL that `_ParseRequestURL` accepts.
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
  or have no host. The failure message does not repeat `url`, so it cannot
  carry credentials from the URL.
  """
  fun apply(url: String): (_RequestTarget | _InvalidRequestURL) =>
    if _HasControlOrWhitespace(url) then
      return _InvalidRequestURL("Unable to parse URL")
    end
    match \exhaustive\ uri.ParseURI(url)
    | let parsed: uri.URI val =>
      match \exhaustive\ parsed.scheme
      | let s: String =>
        if s.lower() != "https" then
          return _InvalidRequestURL("Unable to parse URL")
        end
      | None =>
        return _InvalidRequestURL("Unable to parse URL")
      end
      match \exhaustive\ parsed.authority
      | let auth: uri.URIAuthority =>
        if not (auth.userinfo is None) then
          return _InvalidRequestURL("Unable to parse URL")
        end
        let origin = _ConnectionOrigin(auth)
        if origin.host.size() == 0 then
          return _InvalidRequestURL("Unable to parse URL")
        end
        let path = if parsed.path.size() == 0 then "/" else parsed.path end
        let request_path =
          match \exhaustive\ parsed.query
          | let q: String => path + "?" + q
          | None => path
          end
        _RequestTarget(request_path, origin)
      | None =>
        _InvalidRequestURL("Unable to parse URL")
      end
    | let _: uri.URIParseError val =>
      _InvalidRequestURL("Unable to parse URL")
    end

primitive _DefaultClientConnectionConfig
  """
  The default connection configuration for a request: `http_client`'s defaults
  with a 30-second connection timeout for the TCP connect plus the TLS
  handshake. The timeout does not cover the DNS lookup.
  """
  fun apply(): http_client.ClientConnectionConfig =>
    match \exhaustive\ MakeConnectionTimeout(30_000)
    | let t: ConnectionTimeout =>
      http_client.ClientConnectionConfig(where connection_timeout' = t)
    | let _: ct.ValidationFailure =>
      _Unreachable()
      http_client.ClientConnectionConfig
    end

primitive _OpenConnection
  """
  Parses `url` and opens a TLS `HTTPClientConnection` for `client`, using the
  SSL context from `creds` and the connection settings in `config`. If the TCP
  connect plus the TLS handshake does not finish within `config`'s connection
  timeout, `client` receives `on_connection_failure` with
  `ConnectionFailedTimeout`.
  """
  fun apply(
    creds: Credentials,
    url: String,
    client: http_client.HTTPClientConnectionActor ref,
    config: http_client.ClientConnectionConfig =
      _DefaultClientConnectionConfig())
    : (_OpenedConnection | _InvalidRequestURL)
  =>
    match \exhaustive\ _ParseRequestURL(url)
    | let target: _RequestTarget =>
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
