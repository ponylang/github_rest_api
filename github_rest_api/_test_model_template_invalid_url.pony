use "json"
use "pony_test"
use req = "request"

class \nodoc\ _TestModelTemplateInvalidURL is UnitTest
  """
  A URL template from GitHub data that does not parse gives an `InvalidURL`
  error, without opening a connection.
  """
  fun name(): String => "request-error/model-template-invalid-url"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let json =
      _TestRepositoryJSON("x").update("labels_url", "https://example{.com")
    let repo = RepositoryJSONConverter(JSONNav(json), creds)?
    h.long_test(2_000_000_000)
    repo.create_label("bug").next[None](
      {(result: LabelOrError) =>
        match \exhaustive\ result
        | let _: Label =>
          h.fail("expected a RequestError")
          h.complete(false)
        | let e: req.InvalidURL =>
          // The request URL check reports "Unable to parse URL"; the template
          // parser reports its own message.
          h.assert_ne[String]("Unable to parse URL", e.message())
          h.complete(true)
        | let e: req.RequestError =>
          h.fail("expected InvalidURL, got: " + e.message())
          h.complete(false)
        end
      })
