use "json"
use "promises"
use req = "request"

primitive _IssueAssigneeWrite
  fun apply(
    repository: (String | req.InvalidURL),
    number: I64,
    operation: (AddIssueAssignees | RemoveIssueAssignees),
    logins: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    let p = Promise[IssueOrError]
    match \exhaustive\ repository
    | let base: String =>
      let url: String val = base + "/issues/" + number.string() + "/assignees"
      let body = JSONObject.update("assignees", _StringArrayJSON(logins))
      let receiver = req.ResultReceiver[Issue](p, IssueJSONConverter)
      match \exhaustive\ operation
      | AddIssueAssignees =>
        req.JSONRequester.post(creds, url, body.print(), receiver)
      | RemoveIssueAssignees =>
        req.JSONRequester.delete_with_body(creds, url, body.print(), receiver)
      end
    | let e: req.InvalidURL => p(e)
    end
    p

primitive AddIssueAssignees
  """
  Assign users to an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    logins: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    """
    Pass one to ten logins. GitHub validates the list. Other assignments
    stay in place. An empty string, `.` or `..` for `owner` or `repo`
    causes `InvalidURL` before a connection opens.

    Use push access and a token with write permission for Issues or Pull
    requests. GitHub can ignore changes. Check `assignees` on the returned
    `Issue`. If the list is `None`, the assignments are unknown. Read the
    issue before retrying a write that may have succeeded, including
    after `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, number, logins, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    logins: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    _IssueAssigneeWrite(
      _RepositoryURL(base_url, owner, repo), number, this, logins, creds)

primitive RemoveIssueAssignees
  """
  Remove users from an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    logins: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    """
    Pass one or more logins. GitHub validates the list. Other assignments
    stay in place. An empty string, `.` or `..` for `owner` or `repo`
    causes `InvalidURL` before a connection opens.

    Use push access and a token with write permission for Issues or Pull
    requests. GitHub can ignore changes. Check `assignees` on the returned
    `Issue`. If the list is `None`, the assignments are unknown. Read the
    issue before retrying a write that may have succeeded, including
    after `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, number, logins, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    logins: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    _IssueAssigneeWrite(
      _RepositoryURL(base_url, owner, repo), number, this, logins, creds)
