use "net"
use "pony_test"

primitive \nodoc\ CredentialsTests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestCredentialsReusesDefaultSSLContext)
    test(_TestCredentialsDistinctDefaultSSLContexts)
    test(_TestCredentialsUsesProvidedSSLContext)

class \nodoc\ iso _TestCredentialsReusesDefaultSSLContext is UnitTest
  fun name(): String => "request/credentials/reuses-default-ssl-ctx"

  fun ref apply(h: TestHelper) =>
    let creds = Credentials(TCPConnectAuth(h.env.root))
    h.assert_true(creds.ssl_ctx is None)
    let first = creds._resolved_ssl_ctx()
    let second = creds._resolved_ssl_ctx()
    h.assert_is[SSLContext val](first, second)

class \nodoc\ iso _TestCredentialsDistinctDefaultSSLContexts is UnitTest
  fun name(): String => "request/credentials/distinct-default-ssl-ctx"

  fun ref apply(h: TestHelper) =>
    let auth = TCPConnectAuth(h.env.root)
    let first = Credentials(auth)
    let second = Credentials(auth)
    h.assert_isnt[SSLContext val](
      first._resolved_ssl_ctx(), second._resolved_ssl_ctx())

class \nodoc\ iso _TestCredentialsUsesProvidedSSLContext is UnitTest
  fun name(): String => "request/credentials/uses-provided-ssl-ctx"

  fun ref apply(h: TestHelper) =>
    let custom = recover val SSLContext end
    let creds = Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = custom)
    h.assert_true(creds.ssl_ctx is custom)
    h.assert_is[SSLContext val](custom, creds._resolved_ssl_ctx())
