use "json"
use "promises"
use req = "request"

type RepositoryContent is
  ( RepositoryFile
  | Array[RepositoryDirectoryEntry] val
  | RepositorySymlink
  | RepositorySubmodule )
  """
  The result of looking up a path. A directory gives an array of entries.
  GitHub can return a file when a symlink points to a file in the repository.
  """

type RepositoryContentOrError is (RepositoryContent | req.RequestError)
  """
  The contents of a path or a request error.
  """

type RepositoryFileOrError is (RepositoryFile | req.RequestError)
  """
  A repository file or a request error.
  """

class val RepositoryFile
  """
  A file in a repository. `size` counts bytes before encoding.
  Check `encoding` before decoding `content`. GitHub usually returns
  Base64 text with line breaks. This model preserves those line breaks.
  For a symlink, `sha` can identify the link even when `content`
  contains the target file's data.
  """
  let name: String
  let path: String
  let sha: String
  let size: I64
  let content: String
  let encoding: String

  new val create(
    name': String,
    path': String,
    sha': String,
    size': I64,
    content': String,
    encoding': String)
  =>
    """
    Create a file with its content in the supplied encoding.
    """
    name = name'
    path = path'
    sha = sha'
    size = size'
    content = content'
    encoding = encoding'

class val RepositoryDirectoryEntry
  """
  An item in a directory listing. `kind` is GitHub's `type` field.
  GitHub can list a submodule as `file`. Fetch the item's `path` to
  get the submodule details.
  """
  let name: String
  let path: String
  let sha: String
  let size: I64
  let kind: String

  new val create(
    name': String,
    path': String,
    sha': String,
    size': I64,
    kind': String)
  =>
    """
    Create a directory entry with the type that GitHub reports.
    """
    name = name'
    path = path'
    sha = sha'
    size = size'
    kind = kind'

class val RepositorySymlink
  """
  A symbolic link that GitHub returns without resolving the target.
  Treat `target` as untrusted data.
  """
  let name: String
  let path: String
  let sha: String
  let size: I64
  let target: String

  new val create(
    name': String,
    path': String,
    sha': String,
    size': I64,
    target': String)
  =>
    """
    Create a symbolic link with its target path.
    """
    name = name'
    path = path'
    sha = sha'
    size = size'
    target = target'

class val RepositorySubmodule
  """
  A submodule. `sha` identifies the commit in the other repository.
  Treat `submodule_git_url` as untrusted data.
  """
  let name: String
  let path: String
  let sha: String
  let size: I64
  let submodule_git_url: String

  new val create(
    name': String,
    path': String,
    sha': String,
    size': I64,
    submodule_git_url': String)
  =>
    """
    Create a submodule with its repository URL and commit SHA.
    """
    name = name'
    path = path'
    sha = sha'
    size = size'
    submodule_git_url = submodule_git_url'

primitive RepositoryFileJSONConverter is req.JSONConverter[RepositoryFile]
  """
  Convert a GitHub file response without decoding its contents.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RepositoryFile ? =>
    """
    Require a file with its content and encoding.
    """
    if json("type").as_string()? != "file" then error end
    RepositoryFile(
      json("name").as_string()?,
      json("path").as_string()?,
      json("sha").as_string()?,
      json("size").as_i64()?,
      json("content").as_string()?,
      json("encoding").as_string()?)

primitive RepositoryContentJSONConverter is req.JSONConverter[RepositoryContent]
  """
  Convert the response for one repository path.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RepositoryContent ? =>
    """
    Convert every entry of a directory listing. For a single object,
    require a file, symlink or submodule.
    """
    match json.json()
    | let items: JSONArray =>
      let entries = recover trn Array[RepositoryDirectoryEntry] end
      for item in items.values() do
        let entry = JSONNav(item)
        entries.push(
          RepositoryDirectoryEntry(
            entry("name").as_string()?,
            entry("path").as_string()?,
            entry("sha").as_string()?,
            entry("size").as_i64()?,
            entry("type").as_string()?))
      end
      consume entries
    else
      match json("type").as_string()?
      | "file" => RepositoryFileJSONConverter(json, creds)?
      | "symlink" =>
        RepositorySymlink(
          json("name").as_string()?,
          json("path").as_string()?,
          json("sha").as_string()?,
          json("size").as_i64()?,
          json("target").as_string()?)
      | "submodule" =>
        RepositorySubmodule(
          json("name").as_string()?,
          json("path").as_string()?,
          json("sha").as_string()?,
          json("size").as_i64()?,
          json("submodule_git_url").as_string()?)
      else error
      end
    end

primitive _RepositoryContentURL
  fun apply(
    repository: (String | req.InvalidURL),
    path: (String | None),
    git_ref: (String | None))
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ repository
    | let e: req.InvalidURL => e
    | let base: String =>
      let query =
        match \exhaustive\ git_ref
        | None => ""
        | "" => return req.InvalidURL("Git reference cannot be empty")
        | let name: String => req.QueryParams([("ref", name)])
        end
      match \exhaustive\ path
      | None => base + "/readme" + query
      | "" => base + "/contents" + query
      | let name: String =>
        for part in name.split("/").values() do
          match _ValidPathSegment.check("Path component", part)
          | let e: req.InvalidURL => return e
          end
        end
        match \exhaustive\ _ExpandTemplateSegment(
          base + "/contents{/path}", "path", "Path", name, "Missing path")
        | let url: String => url + query
        | let e: req.InvalidURL => e
        end
      end
    end

primitive GetRepositoryContent
  """
  Fetch a repository file, directory listing, symlink or submodule.
  """
  fun apply(
    owner: String,
    repo: String,
    path: String,
    creds: req.Credentials,
    git_ref: (String | None) = None)
    : Promise[RepositoryContentOrError]
  =>
    """
    Pass an unencoded path relative to the repository root.
    Use `""` for the root. An empty component, `.` or `..` gives
    `InvalidURL`. A directory listing has at most 1,000 entries.
    For larger directories, the list can be incomplete. To list paths
    with `GetGitTree`, pass a tree SHA or reference name and check
    `GitTree.truncated`.

    Pass a branch, tag or commit SHA as `git_ref`. Omit it to use
    the default branch. An empty `git_ref` gives `InvalidURL`.
    A fine-grained token needs read access to Contents. GitHub supports
    full file content up to 1 MB with this response format.
    Check `RepositoryFile.encoding` before decoding the content.
    """
    _apply_at("https://api.github.com", owner, repo, path, creds, git_ref)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    path: String,
    creds: req.Credentials,
    git_ref: (String | None) = None)
    : Promise[RepositoryContentOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), path, creds, git_ref)

  fun _get(
    repository: (String | req.InvalidURL),
    path: String,
    creds: req.Credentials,
    git_ref: (String | None))
    : Promise[RepositoryContentOrError]
  =>
    let p = Promise[RepositoryContentOrError]
    match \exhaustive\ _RepositoryContentURL(repository, path, git_ref)
    | let url: String =>
      let receiver =
        req.ResultReceiver[RepositoryContent](p, RepositoryContentJSONConverter)
      req.JSONRequester.get(creds, url, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive GetRepositoryReadme
  """
  Fetch the preferred README for a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    git_ref: (String | None) = None)
    : Promise[RepositoryFileOrError]
  =>
    """
    Pass a branch, tag or commit SHA as `git_ref`. Omit it to use
    the default branch. An empty `git_ref` gives `InvalidURL`.
    A fine-grained token needs read access to Contents.
    Check `RepositoryFile.encoding` before decoding the content.
    """
    _apply_at("https://api.github.com", owner, repo, creds, git_ref)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    git_ref: (String | None) = None)
    : Promise[RepositoryFileOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), creds, git_ref)

  fun _get(
    repository: (String | req.InvalidURL),
    creds: req.Credentials,
    git_ref: (String | None))
    : Promise[RepositoryFileOrError]
  =>
    let p = Promise[RepositoryFileOrError]
    match \exhaustive\ _RepositoryContentURL(repository, None, git_ref)
    | let url: String =>
      let receiver =
        req.ResultReceiver[RepositoryFile](p, RepositoryFileJSONConverter)
      req.JSONRequester.get(creds, url, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
