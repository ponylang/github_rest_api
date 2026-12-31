use "json"
use "promises"
use req = "request"

primitive _IssueBlockerWrite
  fun apply(
    repository: (String | req.InvalidURL),
    number: I64,
    blocker_id: I64,
    creds: req.Credentials,
    operation: (AddIssueBlocker | RemoveIssueBlocker))
    : Promise[IssueOrError]
  =>
    let p = Promise[IssueOrError]
    match \exhaustive\ repository
    | let base: String =>
      let url: String val =
        base + "/issues/" + number.string() + "/dependencies/blocked_by"
      let receiver = req.ResultReceiver[Issue](p, IssueJSONConverter)
      match \exhaustive\ operation
      | AddIssueBlocker =>
        let body = JSONObject.update("issue_id", blocker_id)
        req.JSONRequester.post(creds, url, body.print(), receiver)
      | RemoveIssueBlocker =>
        let target: String val = url + "/" + blocker_id.string()
        req.JSONRequester.delete(creds, target, receiver)
      end
    | let e: req.InvalidURL => p(e)
    end
    p

primitive AddIssueBlocker
  """
  Mark one issue as a blocker of another.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    blocker_id: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    """
    Pass the repository and `number` of the blocked issue. Use the
    blocking issue's `id` for `blocker_id`. Use a token with Issues write
    permission. An empty string, `.` or `..` for `owner` or `repo` causes
    `InvalidURL` before a connection opens.

    The promise resolves to the `Issue` in GitHub's response or a request
    error. A 301 response gives `UnexpectedStatus`. A null `user` or a
    string in `labels` causes `ConversionFailed` even if GitHub applied
    the change. Check the blockers before retrying a request that may
    have succeeded.
    """
    _apply_at("https://api.github.com", owner, repo, number, blocker_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    blocker_id: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    _IssueBlockerWrite(
      _RepositoryURL(base_url, owner, repo), number, blocker_id, creds, this)

primitive RemoveIssueBlocker
  """
  Remove the dependency between two issues. Both issues remain.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    blocker_id: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    """
    Pass the repository and `number` of the blocked issue. Use the
    blocking issue's `id` for `blocker_id`. Use a token with Issues write
    permission. An empty string, `.` or `..` for `owner` or `repo` causes
    `InvalidURL` before a connection opens.

    The promise resolves to the `Issue` in GitHub's response or a request
    error. A 301 response gives `UnexpectedStatus`. A null `user` or a
    string in `labels` causes `ConversionFailed` even if GitHub applied
    the change. Check the blockers before retrying a request that may
    have succeeded.
    """
    _apply_at("https://api.github.com", owner, repo, number, blocker_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    blocker_id: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    _IssueBlockerWrite(
      _RepositoryURL(base_url, owner, repo), number, blocker_id, creds, this)
