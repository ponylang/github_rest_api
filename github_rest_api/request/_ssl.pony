use "net"

primitive SSLContextFactory
  """
  Creates the SSL context that request actors use when `Credentials.ssl_ctx` is
  None. The context always verifies the server's certificate chain and hostname.
  It trusts the certificate authorities in the Windows root store on Windows,
  and in the TLS library's default locations on other platforms.

  If those hold no usable certificate authorities, verification fails and each
  request fails with `SSL handshake failed`. The context never falls back to an
  unverified connection. To trust other authorities, or to turn verification
  off, pass your own context in `Credentials.ssl_ctx`.
  """
  fun apply(): SSLContext val =>
    recover val
      let ctx = SSLContext .> set_client_verify(true)
      // If loading fails, `ctx` keeps verification on and trusts at most the
      // authorities that loaded. Never turn verification off here.
      try
        // `set_authority(None)` loads the Windows root store on Windows and
        // raises on other platforms.
        ifdef windows then
          ctx.set_authority(None)?
        else
          ctx.set_default_verify_paths()?
        end
      end
      ctx
    end
