use "json"
use "promises"
use req = "request"

type CombinedCommitStatusOrError is (CombinedCommitStatus | req.RequestError)
  """
  The result of fetching a commit's combined status.
  """

class val CombinedCommitStatus
  """
  GitHub combines the latest status in each context. A failure or error
  makes the state `failure`. Otherwise the state is `pending` when there
  are no statuses or any context is pending. The state is `success` when
  every context reports success. Check runs do not contribute to this
  state.

  `state` and `total_count` describe all contexts at the first request.
  `statuses` holds one page. Use `statuses.next_page()` for more contexts.
  For results from `GetCombinedCommitStatus` or its JSON converter,
  a later page for a different SHA causes `ConversionFailed`. Even for
  the same SHA, new reports can change the results between requests.
  """
  let sha: String
  let state: String
  let total_count: I64
  let statuses: PaginatedList[CommitStatus]

  new val create(
    sha': String,
    state': String,
    total_count': I64,
    statuses': PaginatedList[CommitStatus])
  =>
    """
    Supply the aggregate fields and first page from the same combined
    status response. History pages can repeat contexts and do not check
    the commit SHA.
    Pagination sends any token to the URLs in the page links.
    """
    sha = sha'
    state = state'
    total_count = total_count'
    statuses = statuses'

primitive GetCombinedCommitStatus
  """
  Fetches GitHub's combined commit status and one page of the latest
  statuses. Use `GetCommitStatuses` for the history.

  Public statuses need no token. For private repositories use a
  fine-grained token with Commit statuses read access or a classic
  personal access token with the `repo:status` scope.
  """
  fun apply(
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[CombinedCommitStatusOrError]
  =>
    """
    Pass a commit SHA, branch or tag. Use a SHA to keep the target
    fixed across pages. Use `MakePerPage` to set the page size.
    Keep the first response for its aggregate state and context count.

    An empty string, `.` or `..` for `owner`, `repo` or `git_ref` causes
    `InvalidURL`.
    """
    _apply_at("https://api.github.com", owner, repo, git_ref, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[CombinedCommitStatusOrError]
  =>
    _get(_CommitRefURL(base_url, owner, repo, git_ref), creds, per_page)

  fun _get(
    commit_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[CombinedCommitStatusOrError]
  =>
    let p = Promise[CombinedCommitStatusOrError]
    match \exhaustive\ commit_url
    | let url: String =>
      let query =
        match \exhaustive\ per_page
        | let n: PerPage => "?per_page=" + n().string()
        | None => ""
        end
      req.LinkedJSONRequester(
        creds, url + "/status" + query, _CombinedStatusReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p

actor _CombinedStatusReceiver is req.LinkedResultReceiver
  let _p: Promise[CombinedCommitStatusOrError]

  new create(p: Promise[CombinedCommitStatusOrError]) =>
    _p = p

  be success(json: JSONNav, link_header: String, creds: req.Credentials) =>
    try
      _p(CombinedCommitStatusJSONConverter(json, link_header, creds)?)
    else
      _p(req.ConversionFailed)
    end

  be failure(err: req.RequestError) =>
    _p(err)

primitive CombinedCommitStatusJSONConverter
  """
  Converts a combined commit status. Use a trusted `Link` header.
  Pagination sends your token, if any, to the link targets.
  """
  fun apply(json: JSONNav, link_header: String, creds: req.Credentials)
    : CombinedCommitStatus ?
  =>
    """
    Requires `sha`, `state`, `total_count` and a `statuses` array.
    """
    let sha = json("sha").as_string()?
    CombinedCommitStatus(
      sha,
      json("state").as_string()?,
      json("total_count").as_i64()?,
      _CombinedStatusPage(sha)(json, link_header, creds)?)

class val _CombinedStatusPage is _PageJSONConverter[CommitStatus]
  let _sha: String

  new val create(sha: String) =>
    _sha = sha

  fun apply(json: JSONNav, link_header: String, creds: req.Credentials)
    : PaginatedList[CommitStatus] ?
  =>
    if json("sha").as_string()? != _sha then error end
    let statuses = recover trn Array[CommitStatus] end
    for item in json("statuses").as_array()?.values() do
      statuses.push(CommitStatusJSONConverter(JSONNav(item), creds)?)
    end
    (let prev, let next) = _ExtractPaginationLinks(link_header)
    PaginatedList[CommitStatus]._from_page(
      creds, _CombinedStatusPage(_sha), consume statuses, prev, next)
