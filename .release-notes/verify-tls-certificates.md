## Verify TLS certificates by default

Before this change, requests that did not set `Credentials.ssl_ctx` did not verify the server's TLS certificate or hostname on any platform except Windows. Anyone on the network path could read your bearer token and change the responses.

Now, when `Credentials.ssl_ctx` is not set, every request verifies the server's certificate chain and hostname. On Windows, the library trusts the Windows root store. On other platforms, it trusts the default certificate locations of your TLS library. The library never falls back to an unverified connection. Code that calls `SSLContextFactory` directly gets the same behavior.

Most users need no code change. If the default certificate locations hold certificate authorities that verify `api.github.com`, requests work as before.

If the default certificate locations hold no usable certificate authorities, every request fails with the error message `SSL handshake failed` after you upgrade. A minimal container without a CA certificate package is an example of such a host. To fix this, load a CA bundle into your own `SSLContext`, keep verification on, and pass the context as `Credentials.ssl_ctx`.

Before:

```pony
use "net"
use gh = "github_rest_api"
use req = "github_rest_api/request"

actor Main
  new create(env: Env) =>
    let creds = req.Credentials(TCPConnectAuth(env.root), "my-token")
    gh.GetRepository("ponylang", "ponyc", creds)
```

After:

```pony
use "files"
use "net"
use gh = "github_rest_api"
use req = "github_rest_api/request"

actor Main
  new create(env: Env) =>
    let ctx =
      try
        recover val
          SSLContext
            .> set_client_verify(true)
            .> set_authority(
              FilePath(FileAuth(env.root), "/path/to/ca-bundle.pem"))?
        end
      else
        env.err.print("Unable to load the CA bundle")
        return
      end
    let creds =
      req.Credentials(TCPConnectAuth(env.root), "my-token" where ssl_ctx' = ctx)
    gh.GetRepository("ponylang", "ponyc", creds)
```

As a last resort, you can call `set_client_verify(false)` on your context to turn verification off. Only do this if you accept that anyone on the network path can read your token and change the responses.
