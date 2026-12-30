use "json"
use "promises"
use req = "request"

type GitTreeOrError is (GitTree | req.RequestError)
  """
  The result of fetching or creating a Git tree.
  """

class val GitTreeEntry
  """
  One path relative to the requested tree. `kind` holds GitHub's `type`
  field. A directory has kind `"tree"`. A symlink has kind `"blob"`
  and mode `"120000"`. A submodule has kind `"commit"`.

  `sha` identifies the object at this path. GitHub can omit the size
  in bytes or the object URL. A missing or null value gives `None`.
  """
  let path: String
  let mode: String
  let kind: String
  let sha: String
  let size: (I64 | None)
  let url: (String | None)

  new val create(
    path': String,
    mode': String,
    kind': String,
    sha': String,
    size': (I64 | None),
    url': (String | None))
  =>
    """
    Keep the mode as a string to preserve leading zeros.
    """
    path = path'
    mode = mode'
    kind = kind'
    sha = sha'
    size = size'
    url = url'

class val GitTree
  """
  A Git tree listing in the order GitHub returned. After `CreateGitTree`
  succeeds, `sha` identifies the new tree. For a branch, `sha` can
  identify the commit.
  If GitHub omits the tree URL or returns null, `url` is `None`.

  If `truncated` is true, the listing is incomplete. Fetch one level
  at a time with `GetGitTree`. For each entry of kind `"tree"`, pass
  its SHA to fetch that directory.
  """
  let sha: String
  let url: (String | None)
  let entries: Array[GitTreeEntry] val
  let truncated: Bool

  new val create(
    sha': String,
    url': (String | None),
    entries': Array[GitTreeEntry] val,
    truncated': Bool)
  =>
    """
    Pass `true` for `truncated'` when GitHub omits entries.
    """
    sha = sha'
    url = url'
    entries = entries'
    truncated = truncated'

primitive GitTreeJSONConverter is req.JSONConverter[GitTree]
  """
  Convert one Git tree response.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GitTree ? =>
    """
    Require the truncation flag and convert every entry. The tree URL,
    entry URLs and entry sizes can be absent or null.
    """
    let sha = json("sha").as_string()?
    let tree_url = json("url")
    let root_url =
      if not _JSONAbsentOrNull(tree_url) then tree_url.as_string()? end
    let truncated = json("truncated").as_bool()?
    let items = json("tree").as_array()?
    let entries = recover trn Array[GitTreeEntry](items.size()) end
    for item in items.values() do
      let entry = JSONNav(item)
      let size = entry("size")
      let url = entry("url")
      entries.push(
        GitTreeEntry(
          entry("path").as_string()?,
          entry("mode").as_string()?,
          entry("type").as_string()?,
          entry("sha").as_string()?,
          if not _JSONAbsentOrNull(size) then size.as_i64()? end,
          if not _JSONAbsentOrNull(url) then url.as_string()? end))
    end
    GitTree(sha, root_url, consume entries, truncated)

primitive GetGitTree
  """
  List paths in a Git tree by SHA or reference name.
  """
  fun apply(
    owner: String,
    repo: String,
    tree_ref: String,
    creds: req.Credentials,
    recursive: Bool = false)
    : Promise[GitTreeOrError]
  =>
    """
    Pass a tree SHA or a reference such as `"main"`. By default GitHub
    lists one level. Set `recursive` to true to include descendants.
    Check `GitTree.truncated` before treating the list as complete.

    A response body over 10 MiB gives `InvalidHTTPResponse`. If the
    recursive listing is too large, fetch one level at a time.

    Public trees need no token. A fine-grained token needs read access
    to Contents. An empty string, `.` or `..` for `owner`, `repo` or
    `tree_ref` causes `InvalidURL`. A 404 gives `UnexpectedStatus`.
    """
    _apply_at("https://api.github.com", owner, repo, tree_ref, creds, recursive)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    tree_ref: String,
    creds: req.Credentials,
    recursive: Bool = false)
    : Promise[GitTreeOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), tree_ref, creds, recursive)

  fun _get(
    repository: (String | req.InvalidURL),
    tree_ref: String,
    creds: req.Credentials,
    recursive: Bool)
    : Promise[GitTreeOrError]
  =>
    let p = Promise[GitTreeOrError]
    let endpoint =
      match \exhaustive\ repository
      | let base: String =>
        _ExpandTemplateSegment(
          base + "/git/trees{/ref}",
          "ref",
          "Tree reference",
          tree_ref,
          "Missing tree reference")
      | let err: req.InvalidURL => err
      end
    match \exhaustive\ endpoint
    | let url: String =>
      let receiver = req.ResultReceiver[GitTree](p, GitTreeJSONConverter)
      let target = if recursive then url + "?recursive=1" else url end
      req.JSONRequester.get(creds, target, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
