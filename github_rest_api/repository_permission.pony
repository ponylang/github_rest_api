use "json"
use "promises"
use req = "request"

type RepositoryPermissionOrError is (RepositoryPermission | req.RequestError)
  """
  The result of checking one account's access to a repository.
  """

class val RepositoryPermission
  """
  The highest role GitHub reports for an account across all grants.
  `role_name` can be a custom role. GitHub does not identify the grant
  source. `permission` gives the legacy base level, such as `"admin"`,
  `"write"`, `"read"` or `"none"`. GitHub maps maintain to write and
  triage to read.

  `collaborator` holds the nested `user` object. An account can have
  read access to a public repository without appearing in its list of
  collaborators. The nested `User` retains the request credentials.
  """
  let permission: String
  let role_name: String
  let collaborator: Collaborator

  new val create(
    permission': String,
    role_name': String,
    collaborator': Collaborator)
  =>
    """
    Use the top-level `permission` and `role_name` values. Keep the
    account's nested role in `collaborator`.
    """
    permission = permission'
    role_name = role_name'
    collaborator = collaborator'

primitive RepositoryPermissionJSONConverter
  is req.JSONConverter[RepositoryPermission]
  """
  Convert a repository permission response. Use trusted account data.
  The nested `User` can make requests with `creds`.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RepositoryPermission ? =>
    """
    Require strings for `permission` and `role_name`. The `user` object
    must convert with `CollaboratorJSONConverter`.
    """
    RepositoryPermission(
      json("permission").as_string()?,
      json("role_name").as_string()?,
      CollaboratorJSONConverter(json("user"), creds)?)

primitive GetRepositoryPermission
  """
  Check one account's repository access by login. A fine-grained token
  needs read access to Metadata.
  """
  fun apply(
    owner: String,
    repo: String,
    username: String,
    creds: req.Credentials)
    : Promise[RepositoryPermissionOrError]
  =>
    """
    Pass an unescaped login. An empty string, `.` or `..` for `owner`,
    `repo` or `username` gives `InvalidURL`. A 404 response gives
    `UnexpectedStatus`. A successful response can report `"none"`.

    GitHub's schema allows a null `user`. This operation requires an
    account. A null `user` or missing `user.role_name` gives
    `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, username, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    username: String,
    creds: req.Credentials)
    : Promise[RepositoryPermissionOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), username, creds)

  fun _get(
    repository: (String | req.InvalidURL),
    username: String,
    creds: req.Credentials)
    : Promise[RepositoryPermissionOrError]
  =>
    let p = Promise[RepositoryPermissionOrError]
    let endpoint =
      match \exhaustive\ repository
      | let base: String =>
        _ExpandTemplateSegment(
          base + "/collaborators{/username}/permission",
          "username",
          "Username",
          username,
          "Missing username")
      | let err: req.InvalidURL => err
      end
    match \exhaustive\ endpoint
    | let url: String =>
      let receiver =
        req.ResultReceiver[RepositoryPermission](
          p, RepositoryPermissionJSONConverter)
      req.JSONRequester.get(creds, url, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
