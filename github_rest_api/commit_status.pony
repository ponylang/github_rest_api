use "json"
use "promises"
use req = "request"

type CommitStatusOrError is (CommitStatus | req.RequestError)
  """
  The result of posting a commit status.
  """

class val CommitStatus
  """
  One status report for a commit. The context identifies the reporting
  service or task. GitHub ignores case when it compares context names.
  Known states include `pending`, `success`, `failure`
  and `error`. The model preserves other states and omits the creator
  and avatar. GitHub tracks check runs separately.
  """
  let id: I64
  let url: String
  let state: String
  let context: String
  let created_at: String
  let updated_at: String
  let target_url: (String | None)
  let description: (String | None)

  new val create(
    id': I64,
    url': String,
    state': String,
    context': String,
    created_at': String,
    updated_at': String,
    target_url': (String | None),
    description': (String | None))
  =>
    """
    Use `None` for a missing target URL or description.
    """
    id = id'
    url = url'
    state = state'
    context = context'
    created_at = created_at'
    updated_at = updated_at'
    target_url = target_url'
    description = description'

primitive CommitStatusJSONConverter is req.JSONConverter[CommitStatus]
  """
  Converts one status from a create, history or combined status response.
  """
  fun apply(json: JSONNav, creds: req.Credentials): CommitStatus ? =>
    """
    Requires the `target_url` and `description` keys even when they
    hold null.
    """
    CommitStatus(
      json("id").as_i64()?,
      json("url").as_string()?,
      json("state").as_string()?,
      json("context").as_string()?,
      json("created_at").as_string()?,
      json("updated_at").as_string()?,
      JSONNavUtil.string_or_none(json("target_url"))?,
      JSONNavUtil.string_or_none(json("description"))?)

primitive GetCommitStatuses
  """
  Lists commit status reports, newest first. A context can appear
  more than once. Use `GetCombinedCommitStatus` for the latest report
  from each context.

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
    : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
  =>
    """
    Pass a commit SHA, branch or tag. Use a SHA to keep the target
    fixed across pages. Use `MakePerPage` to set the page size.
    Call `next_page` for older reports. GitHub returns an array without
    a commit SHA, so the client cannot detect a moving branch or tag.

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
    : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
  =>
    _get(_CommitRefURL(base_url, owner, repo, git_ref), creds, per_page)

  fun _get(
    commit_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
  =>
    match \exhaustive\ commit_url
    | let url: String =>
      _GetPaginatedList[CommitStatus](
        url + "/statuses", CommitStatusJSONConverter, creds, per_page)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[CommitStatus] | req.RequestError)] .> apply(e)
    end
