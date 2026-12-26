use "json"
use "promises"
use req = "request"

primitive StatePending
  """
  The task has no result yet.
  """

primitive StateSuccess
  """
  The task passed.
  """

primitive StateFailure
  """
  The task failed.
  """

primitive StateError
  """
  An error prevented the task from producing a result.
  """

type CommitStatusState is
  (StatePending | StateSuccess | StateFailure | StateError)
  """
  The states you can post for a commit.
  """

primitive CreateCommitStatus
  """
  Posts a new status report for a commit. A report can affect whether
  GitHub allows a merge. You need push access to the repository. Use
  a fine-grained token with Commit statuses write access or a classic
  personal access token with the `repo:status` scope.

  GitHub allows 1,000 reports per commit and context in a repository.
  Check the history with `GetCommitStatuses` before retrying. GitHub can
  accept a report even if the response never arrives or the client
  returns `ConversionFailed`.
  """
  fun apply(
    owner: String,
    repo: String,
    sha: String,
    state: CommitStatusState,
    creds: req.Credentials,
    context: (String | None) = None,
    description: (String | None) = None,
    target_url: (String | None) = None)
    : Promise[CommitStatusOrError]
  =>
    """
    Wait for the pending report to succeed before you post the result.
    GitHub uses the latest report for each context. If the pending report
    arrives last, it can replace the result.

    Use the same context for a pending report and its result. GitHub
    ignores case when it compares contexts. If you omit the context,
    GitHub uses `default`. Use `target_url` for a link to the task output.

    `None` omits a field. An empty string sends an explicit empty value.
    GitHub validates the report. An empty string, `.` or `..` for `owner`,
    `repo` or `sha` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      sha,
      state,
      creds,
      context,
      description,
      target_url)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    sha: String,
    state: CommitStatusState,
    creds: req.Credentials,
    context: (String | None) = None,
    description: (String | None) = None,
    target_url: (String | None) = None)
    : Promise[CommitStatusOrError]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      _create(
        url + "/statuses/{sha}",
        sha,
        state,
        creds,
        context,
        description,
        target_url)
    | let e: req.InvalidURL => Promise[CommitStatusOrError] .> apply(e)
    end

  fun _create(
    template_url: String,
    sha: String,
    state: CommitStatusState,
    creds: req.Credentials,
    context: (String | None),
    description: (String | None),
    target_url: (String | None))
    : Promise[CommitStatusOrError]
  =>
    let p = Promise[CommitStatusOrError]
    let endpoint =
      _ExpandTemplateSegment(
        template_url,
        "sha",
        "Commit SHA",
        sha,
        "Repository statuses_url template does not accept a commit SHA")
    match \exhaustive\ endpoint
    | let url: String =>
      let value =
        match \exhaustive\ state
        | StatePending => "pending"
        | StateSuccess => "success"
        | StateFailure => "failure"
        | StateError => "error"
        end
      var obj = JSONObject.update("state", value)
      match context
      | let label: String => obj = obj.update("context", label)
      end
      match description
      | let text: String => obj = obj.update("description", text)
      end
      match target_url
      | let link: String => obj = obj.update("target_url", link)
      end
      req.JSONRequester.post(
        creds,
        url,
        obj.print(),
        req.ResultReceiver[CommitStatus](p, CommitStatusJSONConverter))
    | let e: req.InvalidURL => p(e)
    end
    p
