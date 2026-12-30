use "json"
use "promises"
use req = "request"

primitive _SubIssueWrite
  fun apply(
    repository: (String | req.InvalidURL),
    number: I64,
    sub_issue_id: I64,
    creds: req.Credentials,
    operation: (AddSubIssue | RemoveSubIssue),
    replace_parent: Bool = false)
    : Promise[IssueOrError]
  =>
    let p = Promise[IssueOrError]
    match \exhaustive\ repository
    | let base: String =>
      let url: String val = base + "/issues/" + number.string()
      let body = JSONObject.update("sub_issue_id", sub_issue_id)
      let receiver = req.ResultReceiver[Issue](p, IssueJSONConverter)
      match \exhaustive\ operation
      | AddSubIssue =>
        let data = body.update("replace_parent", replace_parent)
        req.JSONRequester.post(
          creds, url + "/sub_issues", data.print(), receiver)
      | RemoveSubIssue =>
        req.JSONRequester.delete_with_body(
          creds, url + "/sub_issue", body.print(), receiver)
      end
    | let e: req.InvalidURL => p(e)
    end
    p

primitive AddSubIssue
  """
  Add an existing issue as a child of another issue.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    sub_issue_id: I64,
    creds: req.Credentials,
    replace_parent: Bool = false)
    : Promise[IssueOrError]
  =>
    """
    Pass the parent's repository and issue `number`. Use the child's `id`
    for `sub_issue_id`. Both repositories must have the same owner.
    Set `replace_parent` to true only to move the child from another parent.

    Use a token with Issues write permission. An empty string, `.` or `..`
    for `owner` or `repo` causes `InvalidURL` before a connection opens.

    The promise resolves to the `Issue` in GitHub's response or a request
    error. A null `user` or a string in `labels` causes `ConversionFailed`
    even if GitHub applied the change. Check the child's parent
    before retrying a request that may have succeeded.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      sub_issue_id,
      creds,
      replace_parent)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    sub_issue_id: I64,
    creds: req.Credentials,
    replace_parent: Bool = false)
    : Promise[IssueOrError]
  =>
    _SubIssueWrite(
      _RepositoryURL(base_url, owner, repo),
      number,
      sub_issue_id,
      creds,
      this,
      replace_parent)

primitive RemoveSubIssue
  """
  Remove the relationship between a parent and child. Both issues remain.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    sub_issue_id: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    """
    Pass the parent's repository and issue `number`. Use the child's `id`
    for `sub_issue_id`. Use a token with Issues write permission.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`
    before a connection opens.

    The promise resolves to the `Issue` in GitHub's response or a request
    error. A null `user` or a string in `labels` causes `ConversionFailed`
    even if GitHub applied the change. Check the parent's sub-issues
    before retrying a request that may have succeeded.
    """
    _apply_at(
      "https://api.github.com", owner, repo, number, sub_issue_id, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    sub_issue_id: I64,
    creds: req.Credentials)
    : Promise[IssueOrError]
  =>
    _SubIssueWrite(
      _RepositoryURL(base_url, owner, repo), number, sub_issue_id, creds, this)
