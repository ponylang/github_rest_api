use "json"
use "promises"
use req = "request"

primitive CreateGitTree
  """
  Create a Git tree without making a commit or moving a branch.
  A fine-grained token needs write access to Contents.
  """
  fun apply(
    owner: String,
    repo: String,
    changes: Array[GitTreeChange] val,
    creds: req.Credentials,
    base_tree: (String | None) = None)
    : Promise[GitTreeOrError]
  =>
    """
    To keep other paths, pass the current commit's `tree_sha` from
    `GetGitCommit` as `base_tree`. With `None`, GitHub builds the tree
    from the supplied entries alone. A commit that uses that tree deletes
    any paths from its parent that the new tree omits.

    Use `GitTreeContent` for text, `GitTreeObject` for an existing SHA
    and `GitTreeDelete` to remove a path. Avoid specifying a directory
    and paths inside it together. The nested paths can overwrite the
    directory contents. Repository readers may see new data even if you
    never commit the tree.

    The request preserves entry order and empty strings. GitHub validates
    the paths and SHAs. An empty string, `.` or `..` for `owner` or `repo`
    causes `InvalidURL`. A 409 or 422 gives `UnexpectedStatus`.

    Check `GitTree.truncated` before using the listing. A response body
    over 10 MiB gives `InvalidHTTPResponse`. The requester repeats the
    POST on same-origin 307 and 308 redirects. GitHub may have stored the
    tree even if the request fails.
    """
    _apply_at("https://api.github.com", owner, repo, changes, creds, base_tree)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    changes: Array[GitTreeChange] val,
    creds: req.Credentials,
    base_tree: (String | None) = None)
    : Promise[GitTreeOrError]
  =>
    _send(_RepositoryURL(base_url, owner, repo), changes, creds, base_tree)

  fun _send(
    repository: (String | req.InvalidURL),
    changes: Array[GitTreeChange] val,
    creds: req.Credentials,
    base_tree: (String | None))
    : Promise[GitTreeOrError]
  =>
    let p = Promise[GitTreeOrError]
    match \exhaustive\ repository
    | let base: String =>
      var entries = JSONArray
      for change in changes.values() do
        entries = entries.push(change._json())
      end
      let tree = JSONObject.update("tree", entries)
      let body =
        match \exhaustive\ base_tree
        | let sha: String => tree.update("base_tree", sha)
        | None => tree
        end
      let receiver = req.ResultReceiver[GitTree](p, GitTreeJSONConverter)
      req.JSONRequester.post(creds, base + "/git/trees", body.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
