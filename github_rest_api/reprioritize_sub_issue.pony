use "json"
use "promises"
use req = "request"

type SubIssuePosition is (BeforeSubIssue | AfterSubIssue)
  """
  The new position of a sub-issue relative to another child of the same parent.
  """

class val BeforeSubIssue
  """
  Place the sub-issue before the specified sibling.
  """
  let sibling_id: I64

  new val create(sibling_id': I64) =>
    """
    Pass the sibling's `Issue.id`.
    """
    sibling_id = sibling_id'

class val AfterSubIssue
  """
  Place the sub-issue after the specified sibling.
  """
  let sibling_id: I64

  new val create(sibling_id': I64) =>
    """
    Pass the sibling's `Issue.id`.
    """
    sibling_id = sibling_id'

primitive ReprioritizeSubIssue
  """
  Move a sub-issue before or after another child of the same parent.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    sub_issue_id: I64,
    position: SubIssuePosition,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    """
    Pass the parent's repository and issue `number`. Use the moving child's
    `id` for `sub_issue_id`. Specify the new position with
    `BeforeSubIssue(sibling.id)` or `AfterSubIssue(sibling.id)`.

    Use a token with Issues write permission. An empty string, `.` or `..`
    for `owner` or `repo` causes `InvalidURL` before a connection opens.
    The promise resolves to the `Issue` in GitHub's response or a request
    error. A null `user` or a string in `labels` causes `ConversionFailed`
    even if GitHub applied the change. Check the sub-issue order on GitHub
    before retrying a request that may have succeeded.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      sub_issue_id,
      position,
      creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    sub_issue_id: I64,
    position: SubIssuePosition,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    _send(
      _RepositoryURL(base_url, owner, repo),
      number,
      sub_issue_id,
      position,
      creds)

  fun _send(
    repository: (String | req.InvalidURL),
    number: I64,
    sub_issue_id: I64,
    position: SubIssuePosition,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    let p = Promise[IssueOrError]
    match \exhaustive\ repository
    | let base: String =>
      let url: String val =
        base + "/issues/" + number.string() + "/sub_issues/priority"
      let body = JSONObject.update("sub_issue_id", sub_issue_id)
      let data =
        match \exhaustive\ position
        | let before: BeforeSubIssue =>
          body.update("before_id", before.sibling_id)
        | let after: AfterSubIssue =>
          body.update("after_id", after.sibling_id)
        end
      let receiver = req.ResultReceiver[Issue](p, IssueJSONConverter)
      req.JSONRequester.patch(creds, url, data.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
