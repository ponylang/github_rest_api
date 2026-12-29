use "json"
use "promises"
use req = "request"

class val Collaborator
  """
  An account with repository access. `role_name` is the highest role
  GitHub finds across all grants. It can be a custom role. This response
  does not identify the source of the grant. `permissions` describes
  the base role or is `None` if GitHub omits the object.

  The `user` retains the credentials from the request. Its methods can
  use them to make further requests.
  """
  let user: User
  let role_name: String
  let permissions: (CollaboratorPermissions | None)

  new val create(
    user': User,
    role_name': String,
    permissions': (CollaboratorPermissions | None) = None)
  =>
    """
    Use the highest role across all grants. Omit the base permissions
    if GitHub did not return them.
    """
    user = user'
    role_name = role_name'
    permissions = permissions'

class val CollaboratorPermissions
  """
  Permissions of a collaborator's base role. `None` for `triage` or
  `maintain` means GitHub omitted the flag.
  """
  let pull: Bool
  let push: Bool
  let admin: Bool
  let triage: (Bool | None)
  let maintain: (Bool | None)

  new val create(
    pull': Bool,
    push': Bool,
    admin': Bool,
    triage': (Bool | None) = None,
    maintain': (Bool | None) = None)
  =>
    """
    Use `None` for an omitted flag and `false` for a permission the
    base role lacks.
    """
    pull = pull'
    push = push'
    admin = admin'
    triage = triage'
    maintain = maintain'

primitive CollaboratorPermissionsJSONConverter
  is req.JSONConverter[CollaboratorPermissions]
  """
  Convert the `permissions` object in a collaborator entry.
  """
  fun apply(json: JSONNav, creds: req.Credentials): CollaboratorPermissions ? =>
    """
    Require boolean `pull`, `push` and `admin` flags. If present, `triage`
    and `maintain` must also be booleans.
    """
    let triage = json("triage")
    let maintain = json("maintain")
    CollaboratorPermissions(
      json("pull").as_bool()?,
      json("push").as_bool()?,
      json("admin").as_bool()?,
      if triage.json() isnt JSONNotFound then triage.as_bool()? end,
      if maintain.json() isnt JSONNotFound then maintain.as_bool()? end)

primitive CollaboratorJSONConverter is req.JSONConverter[Collaborator]
  """
  Convert a repository collaborator. The nested `User` retains `creds`.
  Use trusted account data when supplying a token.
  """
  fun apply(json: JSONNav, creds: req.Credentials): Collaborator ? =>
    """
    Require the fields for `UserJSONConverter` and a string `role_name`.
    If present, `permissions` must be a valid permissions object.
    """
    let flags = json("permissions")
    Collaborator(
      UserJSONConverter(json, creds)?,
      json("role_name").as_string()?,
      if flags.json() isnt JSONNotFound then
        CollaboratorPermissionsJSONConverter(flags, creds)?
      end)

type CollaboratorAffiliation is
  (OutsideCollaborators | DirectCollaborators | AllCollaborators)
  """
  Filter collaborators by their affiliation with the repository.
  """

type CollaboratorPermission is
  ( PullPermission
  | TriagePermission
  | ModeratePermission
  | PushPermission
  | MaintainPermission
  | AdminPermission )
  """
  Filter collaborators by repository permission.
  """

primitive OutsideCollaborators
  """
  Select outside collaborators of an organization repository.
  """
  fun query_value(): String =>
    """
    Return `outside` for the query string.
    """
    "outside"

primitive DirectCollaborators
  """
  Select collaborators with permissions on an organization repository,
  whether or not they belong to the organization.
  """
  fun query_value(): String =>
    """
    Return `direct` for the query string.
    """
    "direct"

primitive AllCollaborators
  """
  Select all collaborators visible to the caller. This is the default.
  """
  fun query_value(): String =>
    """
    Return `all` for the query string.
    """
    "all"

primitive PullPermission
  """
  Select collaborators with the `pull` permission.
  """
  fun query_value(): String =>
    """
    Return `pull` for the query string.
    """
    "pull"

primitive TriagePermission
  """
  Select collaborators with the `triage` permission.
  """
  fun query_value(): String =>
    """
    Return `triage` for the query string.
    """
    "triage"

primitive ModeratePermission
  """
  Select collaborators with the `moderate` permission.
  """
  fun query_value(): String =>
    """
    Return `moderate` for the query string.
    """
    "moderate"

primitive PushPermission
  """
  Select collaborators with the `push` permission.
  """
  fun query_value(): String =>
    """
    Return `push` for the query string.
    """
    "push"

primitive MaintainPermission
  """
  Select collaborators with the `maintain` permission.
  """
  fun query_value(): String =>
    """
    Return `maintain` for the query string.
    """
    "maintain"

primitive AdminPermission
  """
  Select collaborators with the `admin` permission.
  """
  fun query_value(): String =>
    """
    Return `admin` for the query string.
    """
    "admin"

primitive GetRepositoryCollaborators
  """
  List accounts with repository access. This can include access through
  teams and organization defaults. The authenticated user needs write,
  maintain or admin access. For organization repositories the user must
  also belong to the organization. A fine-grained token needs read access
  to Metadata. A classic token needs the `repo` and `read:org` scopes.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    affiliation: (CollaboratorAffiliation | None) = None,
    permission: (CollaboratorPermission | None) = None)
    : Promise[(PaginatedList[Collaborator] | req.RequestError)]
  =>
    """
    GitHub returns all visible collaborators by default. Use `affiliation`
    or `permission` to narrow the list. Use `MakePerPage` to change the
    page size. Calls to `next_page` and `prev_page` send any token to the
    link targets GitHub supplies.

    An empty string, `.` or `..` for `owner` or `repo` gives `InvalidURL`.
    A 404 response gives `UnexpectedStatus`. An invalid entry causes
    `ConversionFailed` for the page.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      creds,
      per_page,
      affiliation,
      permission)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None,
    affiliation: (CollaboratorAffiliation | None) = None,
    permission: (CollaboratorPermission | None) = None)
    : Promise[(PaginatedList[Collaborator] | req.RequestError)]
  =>
    _get(
      _RepositoryURL(base_url, owner, repo),
      creds,
      per_page,
      affiliation,
      permission)

  fun _get(
    target: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None),
    affiliation: (CollaboratorAffiliation | None),
    permission: (CollaboratorPermission | None))
    : Promise[(PaginatedList[Collaborator] | req.RequestError)]
  =>
    match \exhaustive\ target
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      match affiliation
      | let a: CollaboratorAffiliation =>
        params.push(("affiliation", a.query_value()))
      end
      match permission
      | let p: CollaboratorPermission =>
        params.push(("permission", p.query_value()))
      end
      let path: String val =
        url + "/collaborators" + req.QueryParams(consume params)
      _GetPaginatedList[Collaborator](path, CollaboratorJSONConverter, creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[Collaborator] | req.RequestError)] .> apply(e)
    end

primitive CheckRepositoryCollaborator
  """
  Check whether GitHub lists an account as a collaborator. On organization
  repositories this includes access through teams and organization defaults.

  The authenticated user needs push access. A fine-grained token needs
  read access to Metadata. A classic token needs the `repo` and `read:org`
  scopes.
  """
  fun apply(
    owner: String,
    repo: String,
    username: String,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    """
    Pass an unescaped login. An empty string, `.` or `..` for `owner`,
    `repo` or `username` gives `InvalidURL`.

    A 204 response gives `true`. A 404 gives `false`. GitHub can also
    return 404 for a missing or inaccessible repository. An account can
    read a public repository even when this check returns `false`.
    Use `GetRepositoryPermission` to check the account's access level.
    """
    _apply_at("https://api.github.com", owner, repo, username, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    username: String,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    _check(_RepositoryURL(base_url, owner, repo), username, creds)

  fun _check(
    repository: (String | req.InvalidURL),
    username: String,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    let p = Promise[req.BoolOrError]
    match \exhaustive\ _CollaboratorURL(repository, username)
    | let url: String =>
      req.CheckRequester(creds, url, req.BoolResultReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _CollaboratorURL
  fun apply(repository: (String | req.InvalidURL), username: String)
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ repository
    | let base: String =>
      _ExpandTemplateSegment(
        base + "/collaborators{/username}",
        "username",
        "Username",
        username,
        "Missing username")
    | let err: req.InvalidURL => err
    end
