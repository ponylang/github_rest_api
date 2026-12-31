use "promises"
use req = "request"

primitive DeleteIssueFieldValue
  """
  Clear one field on one issue. The field definition and other assignments
  remain. GitHub sends notifications. You need push access to the repository.
  A fine-grained token needs write access to Issues or Pull requests.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    field_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass `Issue.number` as `number` and `IssueFieldValue.issue_field_id`
    as `field_id`. For a single-select field, `IssueFieldValue.value`
    holds the option ID. GitHub validates the IDs. An empty string, `.`
    or `..` for `owner` or `repo` gives `InvalidURL`.

    A 204 response gives `Deleted`. A 404 gives `UnexpectedStatus`.
    GitHub can return 404 when the field has no value on this issue.
    The requester resends DELETE on up to five valid same-origin 307
    or 308 redirects. Check the current value before retrying a failed
    request. A retry can delete a value someone set after the first call.
    """
    _apply_at("https://api.github.com", owner, repo, number, field_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    field_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    _delete(_RepositoryURL(base_url, owner, repo), number, field_id, creds)

  fun _delete(
    repository_url: (String | req.InvalidURL),
    number: I64,
    field_id: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      let target: String =
        url + "/issues/" + number.string() + "/issue-field-values/" +
          field_id.string()
      req.NoContentRequester.delete(creds, target, req.DeletedResultReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p
