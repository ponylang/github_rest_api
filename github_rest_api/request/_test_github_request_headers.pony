use ct = "constrained_types"
use http_client = "http_client"
use "net"
use "pony_test"

actor \nodoc\ GitHubRequestHeadersTests is TestList
  new create(env: Env) =>
    PonyTest(env, this)

  new make() =>
    None

  fun tag tests(test: PonyTest) =>
    test(_TestGitHubRequestHeadersWithToken)
    test(_TestGitHubRequestHeadersNoToken)

class \nodoc\ _TestGitHubRequestHeadersWithToken is UnitTest
  fun name(): String => "request/github-request-headers/with-token"

  fun ref apply(h: TestHelper) =>
    let token =
      match \exhaustive\ MakeGitHubToken("ghp_hdr_test")
      | let t: GitHubToken => t
      | let _: ct.ValidationFailure =>
        h.fail("ghp_hdr_test should be a valid token")
        return
      end
    let creds = Credentials(TCPConnectAuth(h.env.root), token)
    let hdrs: http_client.Headers val = _GitHubRequestHeaders(creds)
    h.assert_eq[USize](4, hdrs.size())
    _TestHeaderValue(h, hdrs, "user-agent", "Pony GitHub Rest API Client")
    _TestHeaderValue(h, hdrs, "accept", "application/vnd.github.v3+json")
    _TestHeaderValue(h, hdrs, "x-github-api-version", "2026-03-10")
    _TestHeaderValue(h, hdrs, "authorization", "Bearer ghp_hdr_test")

class \nodoc\ _TestGitHubRequestHeadersNoToken is UnitTest
  fun name(): String => "request/github-request-headers/no-token"

  fun ref apply(h: TestHelper) =>
    let hdrs: http_client.Headers val =
      _GitHubRequestHeaders(Credentials(TCPConnectAuth(h.env.root)))
    h.assert_eq[USize](3, hdrs.size())
    _TestHeaderValue(h, hdrs, "user-agent", "Pony GitHub Rest API Client")
    _TestHeaderValue(h, hdrs, "accept", "application/vnd.github.v3+json")
    _TestHeaderValue(h, hdrs, "x-github-api-version", "2026-03-10")
    h.assert_true(
      hdrs.get("authorization") is None, "authorization should be absent")

primitive \nodoc\ _TestHeaderValue
  fun apply(
    h: TestHelper,
    hdrs: http_client.Headers box,
    name: String,
    expected: String)
  =>
    match \exhaustive\ hdrs.get(name)
    | let actual: String => h.assert_eq[String](expected, actual)
    | None => h.fail(name + " is missing")
    end
