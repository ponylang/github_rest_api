## Load the default SSL context once per Credentials

Before this change, when `Credentials.ssl_ctx` was `None`, every request built a new default `SSLContext`, loading the system certificate authorities from disk or the Windows root store each time.

Now creating a `Credentials` with `ssl_ctx` set to `None` loads the default `SSLContext` once on the creating actor, using the system certificate authorities. Every request that uses the `Credentials` reuses that `SSLContext`, including requests made through models fetched with the `Credentials`. Later changes to the system certificate authorities do not affect an existing `Credentials`; create a new `Credentials` to reload the certificate authorities.
