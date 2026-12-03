use "json"
use "net"
use "promises"

class val Credentials
  """
  Authentication context for GitHub API requests: a TCP connection authority,
  an optional GitHub token, and an optional SSL context.

  Build the token with `MakeGitHubToken`, which accepts only strings that match
  the RFC 6750 `b64token` grammar, so a token cannot carry a line break or
  other byte that would break the `Authorization` header. A token read from a
  file or an environment variable can end with a newline; remove it first.

  ```pony
  use ct = "constrained_types"

  match \exhaustive\ MakeGitHubToken(token_string)
  | let token: GitHubToken =>
    let creds = Credentials(TCPConnectAuth(env.root), token)
  | let failure: ct.ValidationFailure =>
    for e in failure.errors().values() do env.err.print(e) end
  end
  ```

  When `ssl_ctx` is None, creating a `Credentials` loads the default
  `SSLContext` (see `SSLContextFactory`) once on the creating actor, trusting
  the system certificate authorities. Request actors reuse that `SSLContext`
  for every request that uses this `Credentials`, including requests through
  models fetched with this `Credentials`. Later changes to the system
  certificate authorities do not affect an existing `Credentials`; create a new
  `Credentials` to reload the certificate authorities. When `ssl_ctx` is set,
  request actors use it instead. For example, if the TLS library's default
  locations hold no usable certificate authorities, load a CA bundle and keep
  verification on:

  ```pony
  let ctx =
    try
      recover val
        SSLContext
          .> set_client_verify(true)
          .> set_authority(
            FilePath(FileAuth(env.root), "/path/to/ca-bundle.pem"))?
      end
    else
      // handle a bundle that fails to load
      return
    end
  let creds = Credentials(TCPConnectAuth(env.root), token where ssl_ctx' = ctx)
  ```

  `set_client_verify(false)` turns verification off. Use such a context only
  when you accept that anyone on the network path can read the token and change
  the responses.
  """
  let auth: TCPConnectAuth
  let token: (GitHubToken | None)
  let ssl_ctx: (SSLContext val | None)
  let _effective_ssl_ctx: SSLContext val

  new val create(auth': TCPConnectAuth,
    token': (GitHubToken | None) = None,
    ssl_ctx': (SSLContext val | None) = None)
  =>
    auth = auth'
    token = token'
    ssl_ctx = ssl_ctx'
    _effective_ssl_ctx =
      match \exhaustive\ ssl_ctx'
      | let ctx: SSLContext val => ctx
      | None => SSLContextFactory()
      end

  fun _resolved_ssl_ctx(): SSLContext val =>
    _effective_ssl_ctx

actor ResultReceiver[A: Any val]
  """
  Generic receiver that converts a JSON response into a model type via a
  JSONConverter and fulfills the associated Promise with the result or a
  RequestError.
  """
  let _creds: Credentials
  let _p: Promise[(A | RequestError)]
  let _converter: JSONConverter[A]

  new create(creds: Credentials,
    p: Promise[(A | RequestError)],
    c: JSONConverter[A])
  =>
    _creds = creds
    _p = p
    _converter = c

  be success(json: JSONNav) =>
    try
      _p(_converter(json, _creds)?)
    else
      let m = recover val
        "Unable to convert json for " + JSONTypeString(json)
      end

      _p(RequestError(where message' = m))
    end

  be failure(status: U16, response_body: String, message: String) =>
    _p(RequestError(status, response_body, message))
