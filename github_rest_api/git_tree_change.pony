use "json"

type GitTreeChange is (GitTreeContent | GitTreeObject | GitTreeDelete)
  """
  One change for `CreateGitTree`. Use a path relative to the tree root,
  such as `"docs/index.md"`.
  """

type GitBlobMode is (GitRegularFile | GitExecutable | GitSymlink)
  """
  The file modes that store content in a blob.
  """

type GitTreeMode is (GitBlobMode | GitDirectory | GitSubmodule)
  """
  Each mode determines the type of object that the entry references.
  """

primitive GitRegularFile
  """
  A regular file (blob, mode `100644`).
  """

primitive GitExecutable
  """
  An executable file (blob, mode `100755`).
  """

primitive GitSymlink
  """
  A symbolic link (blob, mode `120000`). The blob contains the link target.
  """

primitive GitDirectory
  """
  A directory (tree, mode `040000`).
  """

primitive GitSubmodule
  """
  A submodule (commit, mode `160000`).
  """

class val GitTreeContent
  """
  Add or replace a file with inline text. GitHub creates the blob.
  For binary data, use `CreateGitBlob` and then `GitTreeObject`.
  """
  let path: String
  let content: String
  let mode: GitBlobMode

  new val create(
    path': String,
    content': String,
    mode': GitBlobMode = GitRegularFile)
  =>
    """
    Pass UTF-8 text. An empty string creates an empty file.
    """
    path = path'
    content = content'
    mode = mode'

  fun _json(): JSONObject =>
    _GitTreeEntryJSON(path, mode).update("content", content)

class val GitTreeObject
  """
  Add or replace an entry with a blob, tree or commit by SHA.
  """
  let path: String
  let sha: String
  let mode: GitTreeMode

  new val create(
    path': String,
    sha': String,
    mode': GitTreeMode = GitRegularFile)
  =>
    """
    Use `GitDirectory` for a tree SHA and `GitSubmodule` for a commit SHA.
    The file modes take a blob SHA.
    """
    path = path'
    sha = sha'
    mode = mode'

  fun _json(): JSONObject =>
    _GitTreeEntryJSON(path, mode).update("sha", sha)

class val GitTreeDelete
  """
  Omit a path from the new tree. The base tree stays unchanged.
  GitHub rejects a deletion if the path does not exist in the base tree.
  """
  let path: String
  let mode: GitTreeMode

  new val create(path': String, mode': GitTreeMode = GitRegularFile) =>
    """
    Pass the mode of the entry in the base tree.
    """
    path = path'
    mode = mode'

  fun _json(): JSONObject =>
    _GitTreeEntryJSON(path, mode).update("sha", None)

primitive _GitTreeEntryJSON
  fun apply(path: String, mode: GitTreeMode): JSONObject =>
    (let bits, let kind) =
      match \exhaustive\ mode
      | GitRegularFile => ("100644", "blob")
      | GitExecutable => ("100755", "blob")
      | GitSymlink => ("120000", "blob")
      | GitDirectory => ("040000", "tree")
      | GitSubmodule => ("160000", "commit")
      end
    JSONObject.update("path", path).update("mode", bits).update("type", kind)
