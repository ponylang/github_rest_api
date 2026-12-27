use "json"
use "promises"
use req = "request"

type IssueLockReason is (LockOffTopic | LockTooHeated | LockResolved | LockSpam)
  """
  A reason GitHub accepts when you lock a conversation.
  """

primitive LockOffTopic
  """
  The conversation went off topic.
  """
  fun json_value(): String =>
    """
    Return the reason GitHub expects.
    """
    "off-topic"

primitive LockTooHeated
  """
  The conversation became too heated.
  """
  fun json_value(): String =>
    """
    Return the reason GitHub expects.
    """
    "too heated"

primitive LockResolved
  """
  The participants resolved the issue.
  """
  fun json_value(): String =>
    """
    Return the reason GitHub expects.
    """
    "resolved"

primitive LockSpam
  """
  The conversation contains spam.
  """
  fun json_value(): String =>
    """
    Return the reason GitHub expects.
    """
    "spam"

primitive _IssueLockWrite
  fun apply(
    repository: (String | req.InvalidURL),
    number: I64,
    action: (IssueLockReason | None | UnlockIssue),
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    match \exhaustive\ repository
    | let base: String =>
      let url: String val = base + "/issues/" + number.string() + "/lock"
      let receiver = req.DeletedResultReceiver(p)
      match \exhaustive\ action
      | UnlockIssue => req.NoContentRequester.delete(creds, url, receiver)
      | None => req.NoContentRequester.put(creds, url, receiver)
      | let reason: IssueLockReason =>
        let body = JSONObject.update("lock_reason", reason.json_value())
        req.NoContentRequester.put_with_body(creds, url, body.print(), receiver)
      end
    | let e: req.InvalidURL => p(e)
    end
    p

primitive LockIssue
  """
  Lock the conversation on an issue or pull request. Use push access
  and a token with write permission for Issues or Pull requests.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    reason: (IssueLockReason | None) = None)
    : Promise[req.DeletedOrError]
  =>
    """
    Pass `None` to lock without a reason. GitHub returns 204 on success.
    The promise then yields `Deleted`. The issue stays in place.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    The requester repeats the write on same-origin 307 and 308 redirects.
    Check the conversation on GitHub before you retry a failed request.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, reason)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    reason: (IssueLockReason | None) = None)
    : Promise[req.DeletedOrError]
  =>
    _IssueLockWrite(
      _RepositoryURL(base_url, owner, repo), number, reason, creds)

primitive UnlockIssue
  """
  Unlock the conversation on an issue or pull request. Use push access
  and a token with write permission for Issues or Pull requests.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    GitHub returns 204 on success.
    The promise then yields `Deleted`. The issue stays in place.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    The requester repeats the write on same-origin 307 and 308 redirects.
    Check the conversation on GitHub before you retry a failed request.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    _IssueLockWrite(
      _RepositoryURL(base_url, owner, repo), number, UnlockIssue, creds)
