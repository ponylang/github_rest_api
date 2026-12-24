use "json"
use "promises"
use req = "request"
use ut = "uri/template"

primitive CreatePullRequest
  """
  Opens a pull request between two branches.
  """
  fun apply(
    owner: String,
    repo: String,
    title: String,
    head: String,
    base: String,
    creds: req.Credentials,
    body: (String | None) = None,
    draft: (Bool | None) = None,
    maintainer_can_modify: (Bool | None) = None,
    head_repo: (String | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Opens a pull request in the repository identified by `owner` and
    `repo`. Set `head` to the source branch and `base` to the target branch.
    For a fork, use `fork_owner:branch` for `head`, where `fork_owner` owns
    the source repository. If the same organization owns both repositories,
    also supply `head_repo`, for example `org/fork`. Set `draft` to true
    to open a draft.

    `None` omits a field. Set `maintainer_can_modify` to true to allow
    maintainers to edit the source branch on a fork. The returned
    `PullRequest` omits the source branch, draft status, and this setting.

    For public repositories, GitHub requires write access to the source
    branch. If you get `ConversionFailed`, check GitHub before retrying.
    GitHub may have accepted the write.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      title,
      head,
      base,
      creds,
      body,
      draft,
      maintainer_can_modify,
      head_repo)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    title: String,
    head: String,
    base: String,
    creds: req.Credentials,
    body: (String | None) = None,
    draft: (Bool | None) = None,
    maintainer_can_modify: (Bool | None) = None,
    head_repo: (String | None) = None)
    : Promise[PullRequestOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/pulls")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      by_url(
        tpl.expand(vars),
        title,
        head,
        base,
        creds,
        body,
        draft,
        maintainer_can_modify,
        head_repo)
    | let e: ut.URITemplateParseError =>
      Promise[PullRequestOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    title: String,
    head: String,
    base: String,
    creds: req.Credentials,
    body: (String | None) = None,
    draft: (Bool | None) = None,
    maintainer_can_modify: (Bool | None) = None,
    head_repo: (String | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Opens a pull request at a trusted API URL. If your credentials
    include a token, the request sends it to that URL.
    """
    let p = Promise[PullRequestOrError]
    let r = req.ResultReceiver[PullRequest](p, PullRequestJSONConverter)
    let json =
      _PullRequestWriteBody(
        title,
        head,
        base,
        body,
        draft,
        maintainer_can_modify,
        head_repo,
        None)
    req.JSONRequester.post(creds, url, json, r)
    p

primitive UpdatePullRequest
  """
  Edits, closes, or reopens a pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    title: (String | None) = None,
    body: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    base: (String | None) = None,
    maintainer_can_modify: (Bool | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Pass `StateClosed` to close a pull request or `StateOpen` to reopen
    it. Use `base` to change the target branch. You cannot change the
    source branch or draft status with this operation.
    `None` omits a field. Set `maintainer_can_modify` to true to allow
    maintainers to edit the source branch on a fork. The returned
    `PullRequest` omits the source branch, draft status, and this setting.

    For public repositories, GitHub requires write access to the source
    branch. If you get `ConversionFailed`, check GitHub before retrying.
    GitHub may have accepted the write.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      creds,
      title,
      body,
      state,
      base,
      maintainer_can_modify)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    title: (String | None) = None,
    body: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    base: (String | None) = None,
    maintainer_can_modify: (Bool | None) = None)
    : Promise[PullRequestOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/pulls{/number}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      by_url(
        tpl.expand(vars),
        creds,
        title,
        body,
        state,
        base,
        maintainer_can_modify)
    | let e: ut.URITemplateParseError =>
      Promise[PullRequestOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials,
    title: (String | None) = None,
    body: (String | None) = None,
    state: (StateOpen | StateClosed | None) = None,
    base: (String | None) = None,
    maintainer_can_modify: (Bool | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Updates a pull request at a trusted API URL. If your credentials
    include a token, the request sends it to that URL.
    """
    let p = Promise[PullRequestOrError]
    let r = req.ResultReceiver[PullRequest](p, PullRequestJSONConverter)
    let json =
      _PullRequestWriteBody(
        title,
        None,
        base,
        body,
        None,
        maintainer_can_modify,
        None,
        state)
    req.JSONRequester.patch(creds, url, json, r)
    p

primitive _PullRequestWriteBody
  """
  Omit absent fields and keep explicit false values in both requests.
  """
  fun apply(
    title: (String | None),
    head: (String | None),
    base: (String | None),
    body: (String | None),
    draft: (Bool | None),
    maintainer_can_modify: (Bool | None),
    head_repo: (String | None),
    state: (StateOpen | StateClosed | None))
    : String val
  =>
    var obj = JSONObject
    match title
    | let value: String => obj = obj.update("title", value)
    end
    match head
    | let value: String => obj = obj.update("head", value)
    end
    match base
    | let value: String => obj = obj.update("base", value)
    end
    match body
    | let value: String => obj = obj.update("body", value)
    end
    match draft
    | let value: Bool => obj = obj.update("draft", value)
    end
    match maintainer_can_modify
    | let value: Bool => obj = obj.update("maintainer_can_modify", value)
    end
    match head_repo
    | let value: String => obj = obj.update("head_repo", value)
    end
    match state
    | let value: (StateOpen | StateClosed) =>
      obj = obj.update("state", value.query_value())
    end
    obj.print()
