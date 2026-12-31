use "json"
use "promises"
use req = "request"
use ut = "uri/template"

class val Repository
  """
  A GitHub repository. Contains the repository's metadata, feature flags,
  counts and API/clone URLs. You can create issues, labels, milestones, pull
  requests, releases and commit statuses. You can delete labels, star or
  unstar a repository, check star status and check assignees. Fetch branches,
  tags, commits, contributors, collaborators, forks, assignees, issues,
  labels, milestones, pull requests, conversation comments, review comments,
  releases and release assets. Compare refs and list, fetch or start workflows.
  List workflow runs, artifacts and Actions caches. Fetch a workflow run, job,
  artifact, check run or check suite by ID. Send events with `create_dispatch`.
  Read languages, topics, repository contents, the license file and the
  preferred README.
  Use `create_file`, `update_file` and `delete_file` to change files.

  `organization`, `network_count`, `subscribers_count`, and `license` are
  `None` when the response omits the field or its value is null. An empty
  repository whose JSON has a null `pushed_at` fails conversion with
  `ConversionFailed`.

  If you construct a repository or convert JSON yourself, use trusted API URL
  fields. If your credentials include a token, calling URL-backed methods on
  the repository sends that token to the corresponding URL field; `star()`,
  `unstar()`, and `is_starred()` always send requests to
  `https://api.github.com`. The `create_dispatch` method also sends the
  event name and payload to an endpoint under `url`. The
  `create_commit_status` method sends the report to `statuses_url`.
  Git reference operations send reference names, any target SHA and any
  token to endpoints under `url`.
  Annotated tag, blob and Git commit lookups send the object SHA and
  any token to endpoints under `url`.
  Tree lookups send the SHA or reference name and any token to an
  endpoint under `url`.
  A job rerun sends the job ID, debug logging setting and any token to
  an endpoint under `url`.
  Release notes previews send tag names, any supplied options and any
  token to an endpoint under `releases_url`.
  Deleting a workflow artifact or Actions cache sends the ID and any
  token to an endpoint under `url`. Code that receives the repository
  can use its stored credentials to delete artifacts or caches.
  The `create_git_commit` method sends the message, tree and parent
  SHAs, any identities, signature and token to `url + "/git/commits"`.
  The `create_git_tree` method sends the changes, any base tree SHA and
  any token to `url + "/git/trees"`.
  The `create_git_blob` method sends the content and any token to
  `url + "/git/blobs"`.
  The `create_git_tag` method sends the tag name, message, target type
  and SHA, any tagger details and any token to `url + "/git/tags"`.
  File writes send the path, commit message, any branch and any token
  to an endpoint under `url`. Creation and replacement send file contents.
  Replacement and deletion send the old blob SHA. Code that receives the
  repository can use its credentials to create, replace or delete files.
  The `set_topics` method sends topic names and any token to an endpoint
  under `url`. Code that receives the repository can use its credentials
  to replace or clear all topics.
  The `get_issue_events` method sends any token to `url + "/issues/events"`.
  If you request another page, the request sends the token to the
  corresponding `Link` target. Users and any issue in an event
  retain the credentials.
  The `get_permission` and `is_collaborator` methods send the login
  and any token to endpoints under `url`.
  Use read-only credentials for inspection.
  Content, README and license lookups send any supplied path, Git reference
  and token to endpoints under `url`.
  """
  let _creds: req.Credentials
  let id: I64
  let node_id: String
  let name: String
  let full_name: String
  let description: (String | None)
  let owner: User
  let private: Bool
  let fork: Bool
  let created_at: String
  let pushed_at: String
  let updated_at: String
  let homepage: (String | None)
  let default_branch: String
  let organization: (User | None)
  let size: I64
  let forks: I64
  let forks_count: I64
  let network_count: (I64 | None)
  let open_issues: I64
  let open_issues_count: I64
  let stargazers_count: I64
  let subscribers_count: (I64 | None)
  let watchers: I64
  let watchers_count: I64
  let language: (String | None)
  let license: (License | None)
  let archived: Bool
  let disabled: Bool
  let has_issues: Bool
  let has_pages: Bool
  let has_projects: Bool
  let has_wiki: Bool
  let url: String
  let html_url: String
  let archive_url: String
  let assignees_url: String
  let blobs_url: String
  let branches_url: String
  let comments_url: String
  let commits_url: String
  let compare_url: String
  let contents_url: String
  let contributors_url: String
  let deployments_url: String
  let downloads_url: String
  let events_url: String
  let forks_url: String
  let git_commits_url: String
  let git_refs_url: String
  let git_tags_url: String
  let issue_comment_url: String
  let issue_events_url: String
  let issues_url: String
  let keys_url: String
  let labels_url: String
  let languages_url: String
  let merges_url: String
  let milestones_url: String
  let notifications_url: String
  let pulls_url: String
  let releases_url: String
  let stargazers_url: String
  let statuses_url: String
  let subscribers_url: String
  let subscription_url: String
  let tags_url: String
  let trees_url: String
  let clone_url: String
  let git_url: String
  let mirror_url: (String | None)
  let ssh_url: String
  let svn_url: String
  // TODO temp_clone_token: ? | None

  new val create(
    creds: req.Credentials,
    id': I64,
    node_id': String,
    name': String,
    full_name': String,
    description': (String | None),
    owner': User,
    private': Bool,
    fork': Bool,
    created_at': String,
    pushed_at': String,
    updated_at': String,
    homepage': (String | None),
    default_branch': String,
    organization': (User | None),
    size': I64,
    forks': I64,
    forks_count': I64,
    network_count': (I64 | None),
    open_issues': I64,
    open_issues_count': I64,
    stargazers_count': I64,
    subscribers_count': (I64 | None),
    watchers': I64,
    watchers_count': I64,
    language': (String | None),
    license': (License | None),
    archived': Bool,
    disabled': Bool,
    has_issues': Bool,
    has_pages': Bool,
    has_projects': Bool,
    has_wiki': Bool,
    url': String,
    html_url': String,
    archive_url': String,
    assignees_url': String,
    blobs_url': String,
    branches_url': String,
    comments_url': String,
    commits_url': String,
    compare_url': String,
    contents_url': String,
    contributors_url': String,
    deployments_url': String,
    downloads_url': String,
    events_url': String,
    forks_url': String,
    git_commits_url': String,
    git_refs_url': String,
    git_tags_url': String,
    issue_comment_url': String,
    issue_events_url': String,
    issues_url': String,
    keys_url': String,
    labels_url': String,
    languages_url': String,
    merges_url': String,
    milestones_url': String,
    notifications_url': String,
    pulls_url': String,
    releases_url': String,
    stargazers_url': String,
    statuses_url': String,
    subscribers_url': String,
    subscription_url': String,
    tags_url': String,
    trees_url': String,
    clone_url': String,
    git_url': String,
    mirror_url': (String | None),
    ssh_url': String,
    svn_url': String)
  =>
    _creds = creds
    id = id'
    node_id = node_id'
    name = name'
    full_name = full_name'
    description = description'
    owner = owner'
    private = private'
    fork = fork'
    created_at = created_at'
    pushed_at = pushed_at'
    updated_at = updated_at'
    homepage = homepage'
    default_branch = default_branch'
    organization = organization'
    size = size'
    forks = forks'
    forks_count = forks_count'
    network_count = network_count'
    open_issues = open_issues'
    open_issues_count = open_issues_count'
    stargazers_count = stargazers_count'
    subscribers_count = subscribers_count'
    watchers = watchers'
    watchers_count = watchers_count'
    language = language'
    license = license'
    archived = archived'
    disabled = disabled'
    has_issues = has_issues'
    has_pages = has_pages'
    has_projects = has_projects'
    has_wiki = has_wiki'
    url = url'
    html_url = html_url'
    archive_url = archive_url'
    assignees_url = assignees_url'
    blobs_url = blobs_url'
    branches_url = branches_url'
    comments_url = comments_url'
    commits_url = commits_url'
    compare_url = compare_url'
    contents_url = contents_url'
    contributors_url = contributors_url'
    deployments_url = deployments_url'
    downloads_url = downloads_url'
    events_url = events_url'
    forks_url = forks_url'
    git_commits_url = git_commits_url'
    git_refs_url = git_refs_url'
    git_tags_url = git_tags_url'
    issue_comment_url = issue_comment_url'
    issue_events_url = issue_events_url'
    issues_url = issues_url'
    keys_url = keys_url'
    labels_url = labels_url'
    languages_url = languages_url'
    merges_url = merges_url'
    milestones_url = milestones_url'
    notifications_url = notifications_url'
    pulls_url = pulls_url'
    releases_url = releases_url'
    stargazers_url = stargazers_url'
    statuses_url = statuses_url'
    subscribers_url = subscribers_url'
    subscription_url = subscription_url'
    tags_url = tags_url'
    trees_url = trees_url'
    clone_url = clone_url'
    git_url = git_url'
    mirror_url = mirror_url'
    ssh_url = ssh_url'
    svn_url = svn_url'

  fun get_labels(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    """
    Lists labels in this repository as a paginated list. Use `MakePerPage` to
    set the page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. If you construct a repository or
    convert JSON yourself, use a trusted `labels_url`. If your credentials
    include a token, `get_labels` sends it there.
    """
    match \exhaustive\ ut.URITemplateParse(labels_url)
    | let tpl: ut.URITemplate =>
      _ListLabels(tpl.expand(ut.URITemplateVariables), _creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Label] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun get_label(label_name: String): Promise[LabelOrError] =>
    """
    Fetches a single label from this repository by name. Passing `""`, `"."`,
    or `".."` for `label_name` fails with `InvalidURL` without sending a
    request. If you construct a repository or convert JSON yourself, use a
    trusted `labels_url`. If your credentials include a token, `get_label`
    sends it there.
    """
    match \exhaustive\ _LabelURL.expand_template(labels_url, label_name)
    | let u: String => GetLabel.by_url(u, _creds)
    | let e: req.InvalidURL => Promise[LabelOrError] .> apply(e)
    end

  fun get_forks(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists forks of this repository as a paginated list. Use `MakePerPage` to
    set the page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. If any fork on the page is an empty
    repository (with a null `pushed_at`), fetching that page fails with
    `ConversionFailed`. If you construct a repository or convert JSON
    yourself, use a trusted `forks_url`. If your credentials include a token,
    `get_forks` sends it there.
    """
    _GetPaginatedRepositories(forks_url, _creds, per_page)

  fun get_languages(): Promise[RepositoryLanguagesOrError] =>
    """
    List language names and byte counts. Use a trusted `languages_url`.
    The request sends any token to that URL. See `GetRepositoryLanguages`
    for access and errors.
    """
    GetRepositoryLanguages._get(languages_url, _creds)

  fun get_topics(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[String] | req.RequestError)]
  =>
    """
    List repository topic names. Use a trusted `url`. The request sends
    any token to an endpoint under that URL. A query or fragment in `url`
    gives `InvalidURL`. See `GetRepositoryTopics` for pagination.
    """
    GetRepositoryTopics._get(
      _RepositoryURL.from_repository(url), _creds, per_page)

  fun set_topics(names: Array[String] val): Promise[RepositoryTopicsOrError] =>
    """
    Replace all topics. GitHub removes omitted topics. An empty array
    clears all topics. To keep existing topics, collect their names from
    every page of `get_topics` before you build the replacement list.
    Use a trusted `url`. The request sends the names and any token
    to an endpoint under that URL. A query or fragment in `url`
    gives `InvalidURL`. Check the topics before you retry.
    See `SetRepositoryTopics` for permissions and errors.
    """
    SetRepositoryTopics._send(
      _RepositoryURL.from_repository(url), names, _creds)

  fun is_collaborator(username: String): Promise[req.BoolOrError] =>
    """
    Check collaborator status by login. Use a trusted `url`. The request
    sends the login and any token to an endpoint under that URL. A query
    or fragment in `url` gives `InvalidURL`. A missing or inaccessible
    repository can also give `false`. See `CheckRepositoryCollaborator`
    for permissions and status codes.
    """
    CheckRepositoryCollaborator._check(
      _RepositoryURL.from_repository(url), username, _creds)

  fun get_permission(username: String): Promise[RepositoryPermissionOrError] =>
    """
    Check one account's access by login. Use a trusted `url`. The request
    sends the login and any token to an endpoint under that URL. A query
    or fragment in `url` gives `InvalidURL`. See `GetRepositoryPermission`
    for permissions and errors.
    """
    GetRepositoryPermission._get(
      _RepositoryURL.from_repository(url), username, _creds)

  fun get_collaborators(
    per_page: (PerPage | None) = None,
    affiliation: (CollaboratorAffiliation | None) = None,
    permission: (CollaboratorPermission | None) = None)
    : Promise[(PaginatedList[Collaborator] | req.RequestError)]
  =>
    """
    List collaborators. Use a trusted `url`. The request sends any token
    to an endpoint under that URL. A query or fragment in `url` gives
    `InvalidURL`. See `GetRepositoryCollaborators` for access requirements,
    filters and pagination.
    """
    GetRepositoryCollaborators._get(
      _RepositoryURL.from_repository(url),
      _creds,
      per_page,
      affiliation,
      permission)

  fun get_contributors(
    include_anonymous: Bool = false,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Contributor] | req.RequestError)]
  =>
    """
    List contributors by commit count. Use a trusted `contributors_url`
    without a query or fragment. The request sends any token to this URL.
    See `GetRepositoryContributors` for anonymous entries and pagination.
    """
    GetRepositoryContributors._list(
      contributors_url, _creds, include_anonymous, per_page)

  fun get_assignees(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[User] | req.RequestError)]
  =>
    """
    Lists the users who can be assigned to issues in this repository as a
    paginated list. Use `MakePerPage` to set the page size (GitHub defaults
    to 30 when `per_page` is `None`) and `next_page()` to fetch the next
    page. If you construct a repository or convert JSON yourself, use a
    trusted `assignees_url`. If your credentials include a token,
    `get_assignees` sends it there.
    """
    match \exhaustive\ ut.URITemplateParse(assignees_url)
    | let tpl: ut.URITemplate =>
      _GetPaginatedUsers(
        tpl.expand(ut.URITemplateVariables), _creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[User] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun can_assign(assignee: String): Promise[req.BoolOrError] =>
    """
    Checks whether `assignee` can be assigned to issues in this repository.
    The returned promise resolves to `true` on HTTP 204 and `false` on HTTP
    404. GitHub also returns 404 when the repository does not exist or is
    inaccessible to your credentials. Passing `""`, `"."`, or `".."` for
    `assignee` fails with `InvalidURL` without sending a request. If you
    construct a repository or convert JSON yourself, use a trusted
    `assignees_url`. If your credentials include a token, `can_assign` sends
    it there.
    """
    match \exhaustive\ _AssigneeURL.expand_template(assignees_url, assignee)
    | let u: String => CheckRepositoryAssignee._by_url(u, _creds)
    | let e: req.InvalidURL => Promise[req.BoolOrError] .> apply(e)
    end

  fun get_content(path: String, git_ref: (String | None) = None)
    : Promise[RepositoryContentOrError]
  =>
    """
    Fetch a repository file, directory listing, symlink or submodule.
    Pass an unencoded path relative to the repository root.
    Use `""` for the root. An empty component, `.` or `..` gives
    `InvalidURL`. A directory listing has at most 1,000 entries.
    For larger directories, the list can be incomplete. To list paths
    with `get_git_tree`, pass a tree SHA or reference name and check
    `GitTree.truncated`.

    Pass a branch, tag or commit SHA as `git_ref`. Omit it to use
    the default branch. An empty `git_ref` gives `InvalidURL`.
    A fine-grained token needs read access to Contents. GitHub supports
    full file content up to 1 MB with this response format.
    Check `RepositoryFile.encoding` before decoding the content.
    Use a trusted `url`. This method sends any token to an endpoint
    under that URL.
    """
    GetRepositoryContent._get(
      _RepositoryURL.from_repository(url), path, _creds, git_ref)

  fun create_file(
    path: String,
    message: String,
    data: Array[U8] val,
    branch: (String | None) = None)
    : Promise[RepositoryFileUpdateOrError]
  =>
    """
    Create a file in one commit. Pass the new file's raw bytes. Omit
    `branch` to use the default branch. Use a trusted `url`.
    The host receives the file, commit details and any token.
    A query or fragment gives `InvalidURL`. See `CreateRepositoryFile`
    for path rules, permissions and retry guidance.
    """
    _RepositoryFileWrite(
      _RepositoryURL.from_repository(url),
      path,
      None,
      message,
      data,
      _creds,
      branch)

  fun update_file(
    path: String,
    sha: String,
    message: String,
    data: Array[U8] val,
    branch: (String | None) = None)
    : Promise[RepositoryFileUpdateOrError]
  =>
    """
    Replace a file in one commit. Pass the current blob SHA and the new
    file's raw bytes. Omit `branch` to use the default branch. Use a
    trusted `url`. The host receives the file, commit details and any token.
    A query or fragment gives `InvalidURL`. See `UpdateRepositoryFile`
    for path rules, permissions and retry guidance.
    """
    _RepositoryFileWrite(
      _RepositoryURL.from_repository(url),
      path,
      sha,
      message,
      data,
      _creds,
      branch)

  fun delete_file(
    path: String,
    sha: String,
    message: String,
    branch: (String | None) = None)
    : Promise[RepositoryFileDeletionOrError]
  =>
    """
    Delete a file in one commit. Pass the current blob SHA. Omit `branch`
    to use the default branch. Use a trusted `url`. The host receives
    the path, SHA, commit details and any token. A query or fragment
    gives `InvalidURL`. See `DeleteRepositoryFile` for permissions,
    path rules and retry advice.
    """
    DeleteRepositoryFile._send(
      _RepositoryURL.from_repository(url),
      path,
      sha,
      message,
      _creds,
      branch)

  fun get_license(git_ref: (String | None) = None)
    : Promise[RepositoryLicenseOrError]
  =>
    """
    Fetch the license file and its metadata. The `license` field on this
    repository contains only metadata when present. Omit `git_ref` for
    the default branch. Use a trusted `url`. The request sends any
    supplied ref and token to an endpoint under that URL. A query or
    fragment in `url` gives `InvalidURL`. See `GetRepositoryLicense`
    for access and errors.
    """
    GetRepositoryLicense._get(
      _RepositoryURL.from_repository(url), _creds, git_ref)

  fun get_readme(git_ref: (String | None) = None)
    : Promise[RepositoryFileOrError]
  =>
    """
    Fetch the preferred README for a repository.
    Pass a branch, tag or commit SHA as `git_ref`. Omit it to use
    the default branch. An empty `git_ref` gives `InvalidURL`.
    A fine-grained token needs read access to Contents.
    Check `RepositoryFile.encoding` before decoding the content.
    Use a trusted `url`. This method sends any token to an endpoint
    under that URL.
    """
    GetRepositoryReadme._get(
      _RepositoryURL.from_repository(url), _creds, git_ref)

  fun get_branches(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Branch] | req.RequestError)]
  =>
    """
    Lists branches in this repository as a paginated list. When `per_page` is
    `None`, GitHub uses its default page size of 30. Use `MakePerPage` to set
    a different page size, and call `next_page()` on the returned list to
    fetch later pages. If you construct a repository or convert JSON yourself,
    use a trusted `branches_url`. If your credentials include a token,
    `get_branches` sends it there.
    """
    match \exhaustive\ ut.URITemplateParse(branches_url)
    | let tpl: ut.URITemplate =>
      _GetPaginatedList[Branch](
        tpl.expand(ut.URITemplateVariables),
        BranchJSONConverter,
        _creds,
        per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Branch] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun get_branch(branch: String): Promise[BranchOrError] =>
    """
    Fetches branch `branch` in this repository. Branch names containing `/`
    (such as `"release/1.x"`) are percent-encoded automatically. Passing
    `""`, `"."`, or `".."` for `branch` resolves the returned promise to
    `InvalidURL` without opening a connection. If you construct a repository
    or convert JSON yourself, use a trusted `branches_url`. If your
    credentials include a token, `get_branch` sends it there.
    """
    match \exhaustive\ _BranchURL.expand_template(branches_url, branch)
    | let u: String => GetBranch._by_url(u, _creds)
    | let e: req.InvalidURL => Promise[BranchOrError] .> apply(e)
    end

  fun get_git_blob(blob_sha: String): Promise[GitBlobOrError] =>
    """
    Fetch the encoded content of a Git blob. See `GetGitBlob` for
    permissions, the response limit and errors. Use a trusted `url`.
    The request sends the SHA and any token to an endpoint under that
    URL. A query or fragment in `url` causes `InvalidURL`.
    """
    GetGitBlob._get(_RepositoryURL.from_repository(url), blob_sha, _creds)

  fun get_git_commit(commit_sha: String): Promise[GitCommitObjectOrError] =>
    """
    Fetch a Git commit object by SHA. See `GetGitCommit` for permissions
    and errors. Use a trusted `url`. The request sends the SHA and any
    token to an endpoint under that URL. A query or fragment in `url`
    causes `InvalidURL`.
    """
    GetGitCommit._get(_RepositoryURL.from_repository(url), commit_sha, _creds)

  fun get_git_reference(git_ref: String): Promise[GitReferenceOrError] =>
    """
    Fetch one Git reference by name.
    Pass `heads/main` or `tags/0.16.0` without the leading `refs/`.
    A missing reference gives `UnexpectedStatus` with status 404.
    Use a trusted `url`. This method sends any token to an endpoint
    under that URL.
    """
    GetGitReference._get(_RepositoryURL.from_repository(url), git_ref, _creds)

  fun get_matching_git_references(prefix: String)
    : Promise[GitReferencesOrError]
  =>
    """
    List references that start with `prefix`.
    Pass a prefix such as `heads/feature` without the leading `refs/`.
    GitHub returns an empty array if nothing matches. An empty prefix
    requests all references in one response. Use a narrow prefix to
    limit memory use.
    Use a trusted `url`. This method sends any token to an endpoint
    under that URL.
    """
    GetMatchingGitReferences._get(
      _RepositoryURL.from_repository(url), prefix, _creds)

  fun create_git_reference(git_ref: String, sha: String)
    : Promise[GitReferenceOrError]
  =>
    """
    Create a Git reference at `sha`. Pass `heads/topic` or `tags/v1`.
    Passing `GitReference.reference` unchanged can select a different name.
    Omit the leading `refs/`. See `CreateGitReference` for permissions.
    GitHub cannot create a reference in an empty repository.
    For `heads/topic`, the request body contains `refs/heads/topic`.
    Use a trusted `url`. This method sends the name, SHA and any token
    to an endpoint under that URL. Check the reference before retrying.
    """
    CreateGitReference._send(
      _RepositoryURL.from_repository(url), git_ref, sha, _creds)

  fun update_git_reference(git_ref: String, sha: String, force: Bool = false)
    : Promise[GitReferenceOrError]
  =>
    """
    Move a Git reference to `sha`. Pass `heads/topic` or `tags/v1`.
    Passing `GitReference.reference` unchanged can select a different name.
    Omit the leading `refs/`. See `UpdateGitReference` for permissions.
    By default, GitHub requires a fast-forward update. Setting `force` to
    `true` can discard work, including changes since you read the reference.
    Use a trusted `url`. This method sends the name, SHA and any token
    to an endpoint under that URL. Check the reference before retrying.
    """
    UpdateGitReference._send(
      _RepositoryURL.from_repository(url), git_ref, sha, _creds, force)

  fun delete_git_reference(git_ref: String): Promise[req.DeletedOrError] =>
    """
    Delete a Git reference. Pass `heads/topic` or `tags/v1`.
    Passing `GitReference.reference` unchanged can select a different name.
    Omit the leading `refs/`. See `DeleteGitReference` for permissions.
    GitHub does not check the current SHA before deletion. You can delete
    a reference that someone else just moved. GitHub rejects attempts to
    delete the default branch.
    Use a trusted `url`. This method sends the name and any token
    to an endpoint under that URL. Check the reference before retrying.
    """
    DeleteGitReference._send(
      _RepositoryURL.from_repository(url), git_ref, _creds)

  fun create_git_commit(
    message: String,
    tree_sha: String,
    parent_shas: Array[String] val,
    author: (GitCommitIdentity | None) = None,
    committer: (GitCommitIdentity | None) = None,
    signature: (String | None) = None)
    : Promise[GitCommitObjectOrError]
  =>
    """
    Create a commit without moving a branch. An empty parent array
    creates a root commit. See `CreateGitCommit` for permissions,
    visibility, defaults and errors. Use a trusted `url`. The request
    sends all arguments and any token to `url + "/git/commits"`.
    A query or fragment in `url` causes `InvalidURL`.
    """
    CreateGitCommit._send(
      _RepositoryURL.from_repository(url),
      message,
      tree_sha,
      parent_shas,
      _creds,
      author,
      committer,
      signature)

  fun create_git_tree(
    changes: Array[GitTreeChange] val,
    base_tree: (String | None) = None)
    : Promise[GitTreeOrError]
  =>
    """
    Create a Git tree. Pass a base tree SHA to keep other paths.
    See `CreateGitTree` for permissions, visibility and errors.
    Use a trusted `url`. The request sends the changes, any base tree
    SHA and any token to `url + "/git/trees"`. A query or fragment in
    `url` causes `InvalidURL`.
    """
    CreateGitTree._send(
      _RepositoryURL.from_repository(url), changes, _creds, base_tree)

  fun create_git_blob(data: Array[U8] val): Promise[GitBlobSummaryOrError] =>
    """
    Store raw bytes as a Git blob. See `CreateGitBlob` for permissions,
    visibility and errors. Use a trusted `url`. The request sends the
    content and any token to `url + "/git/blobs"`. A query or fragment
    in `url` causes `InvalidURL`.
    """
    CreateGitBlob._send(_RepositoryURL.from_repository(url), data, _creds)

  fun create_git_tag(
    tag_name: String,
    message: String,
    object_sha: String,
    object_type: GitTagTarget = TagCommit,
    tagger: (GitTagger | None) = None)
    : Promise[GitTagOrError]
  =>
    """
    Create a tag object without publishing a reference. See `CreateGitTag`
    for permissions and retries. Use a trusted `url`. The request sends
    all arguments and any token to `url + "/git/tags"`. A query or fragment
    in `url` causes `InvalidURL`.
    """
    CreateGitTag._send(
      _RepositoryURL.from_repository(url),
      tag_name,
      message,
      object_sha,
      _creds,
      object_type,
      tagger)

  fun get_git_tree(tree_ref: String, recursive: Bool = false)
    : Promise[GitTreeOrError]
  =>
    """
    List one level of a Git tree or include descendants with `recursive`.
    Check `GitTree.truncated` for an incomplete listing. See `GetGitTree`
    for permissions and errors. Use a trusted `url`. The request sends
    the reference and any token to an endpoint under that URL. A query
    or fragment in `url` causes `InvalidURL`.
    """
    GetGitTree._get(
      _RepositoryURL.from_repository(url), tree_ref, _creds, recursive)

  fun get_git_tag(tag_sha: String): Promise[GitTagOrError] =>
    """
    Fetch an annotated tag object. Pass the `object_sha` from a
    `GitReference` whose `object_type` is `"tag"`. See `GetGitTag`
    for permissions and errors. Use a trusted `url`. The request sends
    the SHA and any token to an endpoint under that URL. A query or
    fragment in `url` causes `InvalidURL`.
    """
    GetGitTag._get(_RepositoryURL.from_repository(url), tag_sha, _creds)

  fun get_tags(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Tag] | req.RequestError)]
  =>
    """
    Lists tags in this repository as a paginated list. When `per_page` is
    `None`, GitHub uses its default page size of 30. Use `MakePerPage` to set
    a different page size, and call `next_page()` on the returned list to
    fetch later pages. If you construct a repository or convert JSON yourself,
    use a trusted `tags_url`. If your credentials include a token, `get_tags`
    sends it there.
    """
    _GetPaginatedList[Tag](tags_url, TagJSONConverter, _creds, per_page)

  fun create_label(
    label_name: String,
    color: (String | None) = None,
    label_description: (String | None) = None)
    : Promise[LabelOrError]
  =>
    """
    Creates a new label on this repository.
    """
    match \exhaustive\ ut.URITemplateParse(labels_url)
    | let tpl: ut.URITemplate =>
      let u: String val = tpl.expand(ut.URITemplateVariables)
      CreateLabel.by_url(
        u,
        label_name,
        _creds,
        color,
        label_description)
    | let e: ut.URITemplateParseError =>
      Promise[LabelOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun get_latest_release(): Promise[ReleaseOrError] =>
    """
    Fetches the latest published release, excluding prereleases.
    """
    _ReleaseQuery.one(releases_url + "/latest", ut.URITemplateVariables, _creds)

  fun get_release_by_tag(tag_name: String): Promise[ReleaseOrError] =>
    """
    Fetches the published release for a tag.
    """
    _ReleaseQuery.one(
      releases_url + "/tags{/tag}",
      ut.URITemplateVariables .> set("tag", tag_name),
      _creds)

  fun get_release(release_id: I64): Promise[ReleaseOrError] =>
    """
    Fetches a release by its numeric ID.
    """
    _ReleaseQuery.one(
      releases_url,
      ut.URITemplateVariables .> set("id", release_id.string()),
      _creds)

  fun get_releases(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Release] | req.RequestError)]
  =>
    """
    Lists releases, including drafts visible to the caller.
    Use `MakePerPage` to set the page size and `next_page()` to continue.
    """
    _ReleaseQuery.list(releases_url, ut.URITemplateVariables, _creds, per_page)

  fun get_release_asset(asset_id: I64): Promise[AssetOrError] =>
    """
    Fetches metadata for a release asset by its numeric ID. Returns an
    `Asset`. Use `Asset.download` or `DownloadReleaseAsset` to get the file
    bytes. A null asset uploader causes `ConversionFailed`.

    If you construct a repository or convert JSON yourself, use a trusted
    `releases_url`. If your credentials include a token, `get_release_asset`
    sends it there.
    """
    match \exhaustive\ ut.URITemplateParse(releases_url + "/assets{/asset_id}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables .> set("asset_id", asset_id.string())
      GetReleaseAsset.by_url(tpl.expand(vars), _creds)
    | let e: ut.URITemplateParseError =>
      Promise[AssetOrError] .> apply(req.InvalidURL(e.message))
    end

  fun generate_release_notes(
    tag_name: String,
    target_commitish: (String | None) = None,
    previous_tag_name: (String | None) = None,
    configuration_file_path: (String | None) = None)
    : Promise[GeneratedReleaseNotesOrError]
  =>
    """
    Preview a release name and body. See `GenerateReleaseNotes` for
    options, permissions and errors. Use a trusted `releases_url`.
    The request sends the options and any token to an endpoint under
    that URL. A query or fragment in the expanded URL gives `InvalidURL`.
    """
    match \exhaustive\ ut.URITemplateParse(releases_url)
    | let tpl: ut.URITemplate =>
      GenerateReleaseNotes._generate(
        tpl.expand(ut.URITemplateVariables),
        tag_name,
        _creds,
        target_commitish,
        previous_tag_name,
        configuration_file_path)
    | let e: ut.URITemplateParseError =>
      Promise[GeneratedReleaseNotesOrError] .> apply(req.InvalidURL(e.message))
    end

  fun create_release(
    tag_name: String,
    release_name: String,
    body: String,
    target_commitish: (String | None) = None,
    draft: Bool = false,
    prerelease: Bool = false)
    : Promise[ReleaseOrError]
  =>
    """
    Creates a new release on this repository.
    """
    match \exhaustive\ ut.URITemplateParse(releases_url)
    | let tpl: ut.URITemplate =>
      let u: String val = tpl.expand(ut.URITemplateVariables)
      CreateRelease.by_url(
        u,
        tag_name,
        release_name,
        body,
        _creds,
        target_commitish,
        draft,
        prerelease)
    | let e: ut.URITemplateParseError =>
      Promise[ReleaseOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun delete_label(label_name: String)
    : Promise[req.DeletedOrError]
  =>
    """
    Deletes a label from this repository. Passing `""`, `"."`, or `".."` for
    `label_name` fails with `InvalidURL` without sending a request. If you
    construct a repository or convert JSON yourself, use a trusted
    `labels_url`. If your credentials include a token, `delete_label` sends
    it there.
    """
    match \exhaustive\ _LabelURL.expand_template(labels_url, label_name)
    | let u: String => DeleteLabel.by_url(u, label_name, _creds)
    | let e: req.InvalidURL => Promise[req.DeletedOrError] .> apply(e)
    end

  fun create_commit_status(
    sha: String,
    state: CommitStatusState,
    context: (String | None) = None,
    status_description: (String | None) = None,
    target_url: (String | None) = None)
    : Promise[CommitStatusOrError]
  =>
    """
    Posts a report for a commit. See `CreateCommitStatus` for permissions,
    defaults and retry guidance. Use a trusted `statuses_url` template.
    This method sends your report and any token to the expanded URL.
    """
    CreateCommitStatus._create(
      statuses_url, sha, state, _creds, context, status_description, target_url)

  fun get_commit(sha: String): Promise[CommitOrError] =>
    """
    Fetches a commit from this repository by its SHA. The commit's `files`
    holds the first page of its changed files; `files.next_page()` fetches the
    next.
    """
    match \exhaustive\ ut.URITemplateParse(commits_url)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("sha", sha)
      let u: String val = tpl.expand(vars)
      GetCommit.by_url(u, _creds)
    | let e: ut.URITemplateParseError =>
      Promise[CommitOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun compare_commits(
    base: String,
    head: String,
    per_page: (PerPage | None) = None)
    : Promise[CommitComparisonOrError]
  =>
    """
    Compares two refs. See `CompareCommits` for paging and conversion limits.
    If you construct a repository or convert JSON yourself, supply a trusted
    `compare_url`. The request sends your token, if any, to the expanded URL.
    """
    CompareCommits._from_template(compare_url, base, head, _creds, per_page)

  fun get_commits(
    sha: String = "",
    path: String = "",
    author: String = "",
    committer: String = "",
    since: String = "",
    until_time: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
  =>
    """
    Lists commits in this repository as a paginated list. `get_commits` omits
    the query parameter for any empty filter. Pass filters with `where` named
    arguments to avoid mixing up adjacent `String` parameters:

    - `sha`: Branch name, tag name, or commit SHA to start listing from
      (defaults to the repository's default branch).
    - `path`: Only return commits containing this file path.
    - `author`: GitHub username or email address of the commit author.
    - `committer`: GitHub username or email address of the committer.
    - `since`: Only return commits with a committer date on or after this
      ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`).
    - `until_time`: Only return commits with a committer date on or before
      this ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`; maps to GitHub's
      `until` query parameter).

    GitHub evaluates `since` and `until_time` against commit committer dates;
    `CommitSummary` and `GitPerson` omit commit dates. When `per_page` is
    `None`, GitHub uses its default page size of 30. Use `MakePerPage` to set
    a different page size, and call `next_page()` on the returned list to
    fetch later pages.

    For an empty repository, GitHub responds with HTTP 409 Conflict, and
    `get_commits` resolves the returned promise to `UnexpectedStatus` with
    `status() == 409`. A null `commit.author` or `commit.committer` on any
    commit on the page causes `ConversionFailed`.

    If you construct a repository or convert JSON yourself, use a trusted
    `commits_url`; if your credentials include a token, `get_commits` sends
    that token there. When `commits_url` is a malformed URI template,
    `get_commits` resolves the returned promise to `InvalidURL` without
    opening a connection.
    """
    match \exhaustive\ ut.URITemplateParse(commits_url)
    | let tpl: ut.URITemplate =>
      GetRepositoryCommits._list(
        tpl.expand(ut.URITemplateVariables),
        _creds,
        sha,
        path,
        author,
        committer,
        since,
        until_time,
        per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[CommitSummary] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun get_issue_comment(comment_id: I64): Promise[IssueCommentOrError] =>
    """
    Fetches one issue or pull request conversation comment by comment ID.
    """
    match \exhaustive\ _IssueCommentURL.expand(issue_comment_url, comment_id)
    | let u: String => GetIssueComment.by_url(u, _creds)
    | let e: ut.URITemplateParseError =>
      Promise[IssueCommentOrError] .> apply(req.InvalidURL(e.message))
    end

  fun get_issue_events(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
  =>
    """
    List events for this repository's issues and pull requests. Use a
    trusted `url`. A query or fragment gives `InvalidURL`. See
    `GetRepositoryIssueEvents` for access, pagination and errors.
    """
    GetRepositoryIssueEvents._get(
      _RepositoryURL.from_repository(url), _creds, per_page)

  fun get_issue_comments(
    sort: (SortByCreated | SortByUpdated) = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[IssueComment] | req.RequestError)]
  =>
    """
    Lists conversation comments across issues and pull requests, excluding
    inline code review comments (use `get_pull_request_review_comments` for
    inline review comments). The default order is oldest creation time
    first. Use `SortByUpdated` and `SortDescending` to list the most
    recently updated comments first.

    Set `since` to an ISO 8601 timestamp to request comments updated after
    that time. An empty string omits the filter. Use `MakePerPage` to set
    the page size and `next_page()` to fetch the next page.
    """
    GetRepositoryIssueComments._list(
      _IssueCommentURL.expand(issue_comment_url),
      _creds,
      sort,
      direction,
      since,
      per_page)

  fun create_issue(
    title: String,
    body: (String | None) = None,
    labels: (Array[String] val | None) = None,
    assignees: (Array[String] val | None) = None,
    issue_type: (String | None) = None,
    milestone: (I64 | None) = None)
    : Promise[IssueOrError]
  =>
    """
    Creates an issue in this repository. See `CreateIssue` for the optional
    fields and permissions. Use a trusted `issues_url` when constructing a
    repository. The request sends your token there if you supplied one.
    """
    match \exhaustive\ ut.URITemplateParse(issues_url)
    | let tpl: ut.URITemplate =>
      CreateIssue.by_url(
        tpl.expand(ut.URITemplateVariables),
        title,
        _creds,
        body,
        labels,
        assignees,
        issue_type,
        milestone)
    | let e: ut.URITemplateParseError =>
      Promise[IssueOrError] .> apply(req.InvalidURL(e.message))
    end

  fun get_issue(number: I64): Promise[IssueOrError] =>
    """
    Fetches a single issue from this repository by its number.
    """
    match \exhaustive\ ut.URITemplateParse(issues_url)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("number", number.string())
      let u: String val = tpl.expand(vars)
      GetIssue.by_url(u, _creds)
    | let e: ut.URITemplateParseError =>
      Promise[IssueOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun get_issues(
    labels: String = "",
    state: IssueState = StateOpen,
    sort: IssueSort = SortByCreated,
    direction: SortDirection = SortDescending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Issue] | req.RequestError)]
  =>
    """
    Lists issues in this repository as a paginated list.

    `labels` is a comma-separated list of label names. An issue matches only
    when it has all listed labels. When `labels` is empty, `get_issues` omits
    the filter.

    `state` filters issues by state: `StateOpen`, `StateClosed`, or `StateAll`.

    `sort` orders results by creation time, update time, or comment count.
    `direction` orders results ascending or descending.

    `since` filters to issues updated at or after an ISO 8601 timestamp
    (`YYYY-MM-DDTHH:MM:SSZ`). When `since` is empty, `get_issues` omits the
    filter. For an invalid non-empty value, GitHub responds with status 422.
    In that case, `get_issues` fulfills the returned promise with an
    `UnexpectedStatus` error whose `status()` is 422 and whose `response_body()`
    returns GitHub's response.

    `per_page` sets the page size from 1 to 100 (construct with `MakePerPage`).
    When `per_page` is `None`, GitHub uses its default of 30.
    """
    match \exhaustive\ ut.URITemplateParse(issues_url)
    | let tpl: ut.URITemplate =>
      let u: String val =
        tpl.expand(ut.URITemplateVariables)
      GetRepositoryIssues.by_url(
        u + _IssueListQueryParams(
          where labels = labels,
          state = state,
          sort = sort,
          direction = direction,
          since = since,
          per_page = per_page),
        _creds)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Issue] | req.RequestError)]
        .> apply(
          req.InvalidURL(e.message))
    end

  fun create_pull_request(
    title: String,
    head: String,
    base: String,
    body: (String | None) = None,
    draft: (Bool | None) = None,
    maintainer_can_modify: (Bool | None) = None,
    head_repo: (String | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Opens a pull request from `head` into `base`. See `CreatePullRequest`
    for fork and draft options. If you construct a repository yourself,
    use a trusted `pulls_url`. The request sends your token there if you
    supply one.
    """
    match \exhaustive\ ut.URITemplateParse(pulls_url)
    | let tpl: ut.URITemplate =>
      CreatePullRequest.by_url(
        tpl.expand(ut.URITemplateVariables),
        title,
        head,
        base,
        _creds,
        body,
        draft,
        maintainer_can_modify,
        head_repo)
    | let e: ut.URITemplateParseError =>
      Promise[PullRequestOrError] .> apply(req.InvalidURL(e.message))
    end

  fun get_pull_requests(
    state: IssueState = StateOpen,
    head: String = "",
    base: String = "",
    sort: PullRequestSort = SortByCreated,
    direction: SortDirection = SortDescending,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequest] | req.RequestError)]
  =>
    """
    Lists open pull requests by default, newest first. Use `StateClosed`
    or `StateAll` to change the state filter. Set `head` to `owner:branch`
    and `base` to the target branch name. An empty string omits that filter.

    Every sort defaults to descending order. Pass `SortAscending` to reverse
    it. Use `MakePerPage` to set the page size and `next_page()` to fetch
    the next page. A null `base.user` causes `ConversionFailed` for the page.
    """
    match \exhaustive\ ut.URITemplateParse(pulls_url)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
      let params =
        _PullRequestListQueryParams(
          state, head, base, sort, direction, per_page)
      GetRepositoryPullRequests.by_url(tpl.expand(vars) + params, _creds)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[PullRequest] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun get_pull_request(number: I64)
    : Promise[PullRequestOrError]
  =>
    """
    Fetches a single pull request from this repository by its
    number.
    """
    match \exhaustive\ ut.URITemplateParse(pulls_url)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("number", number.string())
      let u: String val = tpl.expand(vars)
      GetPullRequest.by_url(u, _creds)
    | let e: ut.URITemplateParseError =>
      Promise[PullRequestOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun get_check_run(check_run_id: I64): Promise[CheckRunOrError] =>
    """
    Fetches one check run by ID. Use a trusted repository `url`.
    This method sends your token, if any, to that host. A query or
    fragment in `url` causes `InvalidURL`.
    """
    GetCheckRun._get(_RepositoryURL.from_repository(url), check_run_id, _creds)

  fun get_check_suite(check_suite_id: I64): Promise[CheckSuiteOrError] =>
    """
    Fetch one check suite by ID. Use a trusted repository `url`.
    This method sends any token to that host. A query or fragment in
    `url` gives `InvalidURL`.
    """
    GetCheckSuite._get(
      _RepositoryURL.from_repository(url), check_suite_id, _creds)

  fun get_check_suite_runs(
    check_suite_id: I64,
    per_page: (PerPage | None) = None,
    check_name: String = "",
    status: (CheckRunStatus | None) = None,
    filter: (CheckRunFilter | None) = None)
    : Promise[(PaginatedList[CheckRun] | req.RequestError)]
  =>
    """
    List check runs in a suite. See `GetCheckSuiteRuns` for filters.
    Use a trusted repository `url`. This method sends the check name
    and any token to that host. Page requests send the token to the
    corresponding `Link` targets. A query or fragment in `url` gives
    `InvalidURL`.
    """
    GetCheckSuiteRuns._get(
      _RepositoryURL.from_repository(url),
      check_suite_id,
      _creds,
      per_page,
      check_name,
      status,
      filter)

  fun get_check_run_annotations(
    check_run_id: I64,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
  =>
    """
    List diagnostics for a check run. Use a trusted repository `url`.
    This method sends any token to that host. Page requests send the
    token to the corresponding `Link` targets. A query or fragment in
    `url` gives `InvalidURL`.
    """
    GetCheckRunAnnotations._get(
      _RepositoryURL.from_repository(url), check_run_id, _creds, per_page)

  fun get_workflow_artifact(artifact_id: I64)
    : Promise[WorkflowArtifactOrError]
  =>
    """
    Fetches metadata for one artifact by ID. Use a trusted repository
    `url`. This method sends your token, if any, to that host. A query
    or fragment in `url` causes `InvalidURL`.
    """
    GetWorkflowArtifact._get(
      _RepositoryURL.from_repository(url), artifact_id, _creds)

  fun delete_workflow_artifact(artifact_id: I64): Promise[req.DeletedOrError] =>
    """
    Permanently delete a workflow artifact by ID. Use a trusted `url`.
    The request sends the ID and any token to an endpoint under that URL.
    A query or fragment in `url` gives `InvalidURL`. See
    `DeleteWorkflowArtifact` for permissions and retry guidance.
    """
    DeleteWorkflowArtifact._delete(
      _RepositoryURL.from_repository(url), artifact_id, _creds)

  fun get_workflow_artifacts(
    per_page: (PerPage | None) = None,
    artifact_name: String = "")
    : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
  =>
    """
    Lists artifact metadata across workflow runs. Use `artifact_name`
    to filter by name. Use a trusted repository `url`. This method
    sends your token, if any, to that host. A query or fragment in
    `url` causes `InvalidURL`.
    """
    GetRepositoryWorkflowArtifacts._get(
      _RepositoryURL.from_repository(url), _creds, per_page, artifact_name)

  fun get_actions_caches(
    per_page: (PerPage | None) = None,
    git_ref: String = "",
    key: String = "",
    sort: (ActionsCacheSort | None) = None,
    direction: (SortDirection | None) = None)
    : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
  =>
    """
    List caches with `GetRepositoryActionsCaches`. Use a trusted `url`.
    The host receives the filters and any token. A query or fragment
    in `url` gives `InvalidURL`.
    """
    GetRepositoryActionsCaches._get(
      _RepositoryURL.from_repository(url),
      _creds,
      per_page,
      git_ref,
      key,
      sort,
      direction)

  fun delete_actions_cache(cache_id: I64): Promise[req.DeletedOrError] =>
    """
    Delete one GitHub Actions cache by ID. Use a trusted `url`.
    The request sends the ID and any token to an endpoint under that URL.
    A query or fragment in `url` gives `InvalidURL`. See
    `DeleteActionsCache` for permissions and retry guidance.
    """
    DeleteActionsCache._delete(
      _RepositoryURL.from_repository(url), cache_id, _creds)

  fun get_workflows(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Workflow] | req.RequestError)]
  =>
    """
    Lists GitHub Actions workflows. Use a trusted repository `url`.
    This method sends your token, if any, to that host. A query or
    fragment in `url` causes `InvalidURL`.
    """
    GetRepositoryWorkflows._get(
      _RepositoryURL.from_repository(url), _creds, per_page)

  fun get_workflow(workflow: String): Promise[WorkflowOrError] =>
    """
    Fetches a workflow by file name or decimal ID. See `GetWorkflow`.
    Use a trusted repository `url`. This method sends your token, if any,
    to that host. A query or fragment in `url` causes `InvalidURL`.
    """
    GetWorkflow._get(_RepositoryURL.from_repository(url), workflow, _creds)

  fun get_workflow_job(job_id: I64): Promise[WorkflowJobOrError] =>
    """
    Fetches one GitHub Actions job by ID. Use a trusted repository `url`.
    This method sends your token, if any, to that host. A query or
    fragment in `url` causes `InvalidURL`.
    """
    GetWorkflowJob._get(
      _RepositoryURL.from_repository(url), job_id, _creds)

  fun rerun_workflow_job(job_id: I64, enable_debug_logging: Bool = false)
    : Promise[WorkflowRunRequestOrError]
  =>
    """
    Rerun a job and its dependent jobs. Use a trusted repository `url`.
    This method sends the job ID, debug logging setting and any token
    to that host. A query or fragment in `url` gives `InvalidURL`.
    A rerun can repeat side effects. See `RerunWorkflowJob` for
    permissions and retry guidance.
    """
    RerunWorkflowJob._rerun(
      _RepositoryURL.from_repository(url), job_id, _creds, enable_debug_logging)

  fun get_workflow_run(run_id: I64): Promise[WorkflowRunOrError] =>
    """
    Fetches one GitHub Actions run by ID. Use a trusted repository `url`.
    This method sends your token, if any, to that host. A query or
    fragment in `url` causes `InvalidURL`.
    """
    GetWorkflowRun._get(
      _RepositoryURL.from_repository(url), run_id, _creds)

  fun get_workflow_runs(
    branch: String = "",
    event: String = "",
    head_sha: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
  =>
    """
    Lists GitHub Actions runs. See `GetRepositoryWorkflowRuns` for filters
    and limits. Use a trusted repository `url`. This method sends your
    token, if any, to that host. A query or fragment causes `InvalidURL`.
    """
    GetRepositoryWorkflowRuns._get(
      _RepositoryURL.from_repository(url),
      _creds,
      branch,
      event,
      head_sha,
      per_page)

  fun create_dispatch(
    event_type: String,
    client_payload: (Array[(String, JSONValue)] val | None) = None)
    : Promise[req.DeletedOrError]
  =>
    """
    Sends a `repository_dispatch` event. See `CreateRepositoryDispatch`
    for payload limits and retry guidance. `Deleted` means GitHub accepted
    the event. Use a trusted `url`. This method sends your event, payload
    and any token to that host. A query or fragment causes `InvalidURL`.
    """
    CreateRepositoryDispatch._dispatch(
      _RepositoryURL.from_repository(url),
      event_type,
      _creds,
      client_payload)

  fun dispatch_workflow(
    workflow: String,
    git_ref: String,
    inputs: (Array[(String, (String | Bool | I64))] val | None) = None)
    : Promise[WorkflowDispatchOrError]
  =>
    """
    Starts a GitHub Actions workflow on a branch or tag. Pass the workflow
    file name or its decimal ID as a string. See `DispatchWorkflow` for
    input handling and retry precautions.

    Supply a token with Actions write access when fetching the repository.
    For a classic personal access token, use the `repo` scope.

    Use a trusted repository `url`. A query or fragment in that URL causes
    `InvalidURL`. This method sends the ref, inputs and any bearer token to
    the workflow dispatch endpoint under that URL.
    """
    DispatchWorkflow._dispatch(
      _RepositoryURL.from_repository(url),
      workflow,
      git_ref,
      _creds,
      inputs)

  fun star(): Promise[req.DeletedOrError] =>
    """
    Stars this repository on `https://api.github.com` for the authenticated
    user using `owner.login` and `name`. The returned promise resolves to
    `Deleted` on HTTP 204, or to `InvalidURL` without sending a request if
    `owner.login` or `name` is `""`, `"."`, or `".."`.
    """
    _star_at("https://api.github.com")

  fun _star_at(base_url: String): Promise[req.DeletedOrError] =>
    StarRepository._apply_at(base_url, owner.login, name, _creds)

  fun unstar(): Promise[req.DeletedOrError] =>
    """
    Unstars this repository on `https://api.github.com` for the authenticated
    user using `owner.login` and `name`. The returned promise resolves to
    `Deleted` on HTTP 204, or to `InvalidURL` without sending a request if
    `owner.login` or `name` is `""`, `"."`, or `".."`.
    """
    _unstar_at("https://api.github.com")

  fun _unstar_at(base_url: String): Promise[req.DeletedOrError] =>
    UnstarRepository._apply_at(base_url, owner.login, name, _creds)

  fun is_starred(): Promise[req.BoolOrError] =>
    """
    Checks whether this repository is starred by the authenticated user by
    querying `https://api.github.com` with `owner.login` and `name`. The
    returned promise resolves to `true` on HTTP 204 and `false` on HTTP 404.
    GitHub also returns 404 when the repository does not exist or is
    inaccessible to your credentials. The returned promise resolves to
    `InvalidURL` without sending a request if `owner.login` or `name` is `""`,
    `"."`, or `".."`.
    """
    _is_starred_at("https://api.github.com")

  fun _is_starred_at(base_url: String): Promise[req.BoolOrError] =>
    CheckRepositoryStar._apply_at(base_url, owner.login, name, _creds)

  fun get_milestones(
    state: MilestoneState = StateOpen,
    sort: MilestoneSort = SortByDueOn,
    direction: SortDirection = SortAscending,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Milestone] | req.RequestError)]
  =>
    """
    Lists open milestones in this repository by default, sorted by due date in
    ascending order. Use `StateClosed` or `StateAll` to change the state
    filter, `SortByCompleteness` to sort by completion percentage, and
    `SortDescending` to reverse the sort order. Use `MakePerPage` to set the
    page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. A null `creator` on any milestone on
    the page causes `ConversionFailed`.

    If you construct a repository or convert JSON yourself, use a trusted
    `milestones_url`; if your credentials include a token, this method sends
    that token there. A malformed `milestones_url` template resolves the
    returned promise to `InvalidURL` without opening a connection.
    """
    match \exhaustive\ ut.URITemplateParse(milestones_url)
    | let tpl: ut.URITemplate =>
      GetRepositoryMilestones._list(
        tpl.expand(ut.URITemplateVariables),
        _creds,
        state,
        sort,
        direction,
        per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Milestone] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun get_milestone(number: I64): Promise[MilestoneOrError] =>
    """
    Fetches milestone `number` in this repository. A null `creator` in the
    response causes `ConversionFailed`.

    If you construct a repository or convert JSON yourself, use a trusted
    `milestones_url`; if your credentials include a token, this method sends
    that token there. A malformed `milestones_url` template or one that does
    not accept a milestone number resolves the returned promise to
    `InvalidURL` without opening a connection.
    """
    match \exhaustive\ _MilestoneURL.expand_template(milestones_url, number)
    | let u: String => GetMilestone._by_url(u, _creds)
    | let e: req.InvalidURL => Promise[MilestoneOrError] .> apply(e)
    end

  fun create_milestone(
    title: String,
    state: (StateOpen | StateClosed | None) = None,
    milestone_description: (String | None) = None,
    due_on: (String | None) = None)
    : Promise[MilestoneOrError]
  =>
    """
    Creates a milestone with `title` in this repository. Passing `None` omits
    optional fields (GitHub defaults `state` to `"open"`). Pass `due_on` as an
    ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`).

    If the returned promise resolves to `ConversionFailed`, check GitHub
    before retrying because GitHub may have accepted the write. A null
    `creator` in the response causes `ConversionFailed`.

    If you construct a repository or convert JSON yourself, use a trusted
    `milestones_url`; if your credentials include a token, this method sends
    that token there. A malformed `milestones_url` template resolves the
    returned promise to `InvalidURL` without opening a connection.
    """
    match \exhaustive\ ut.URITemplateParse(milestones_url)
    | let tpl: ut.URITemplate =>
      CreateMilestone._by_url(
        tpl.expand(ut.URITemplateVariables),
        title,
        _creds,
        state,
        milestone_description,
        due_on)
    | let e: ut.URITemplateParseError =>
      Promise[MilestoneOrError] .> apply(req.InvalidURL(e.message))
    end

  fun get_pull_request_review_comments(
    sort: PullRequestReviewCommentSort = SortByCreated,
    direction: SortDirection = SortAscending,
    since: String = "",
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
  =>
    """
    Lists inline review comments across pull requests in this repository by
    creation time in ascending order by default. Use `SortByUpdated` and
    `SortDescending` to list the most recently updated comments first.

    Set `since` to an ISO 8601 timestamp (`YYYY-MM-DDTHH:MM:SSZ`) to request
    comments updated at or after that time. `get_pull_request_review_comments`
    omits `since` when empty. Use `MakePerPage` to set the page size (GitHub
    defaults to 30 when `per_page` is `None`) and `next_page()` to fetch later
    pages.

    If you construct a repository or convert JSON yourself, use a trusted
    `pulls_url`; if your credentials include a token,
    `get_pull_request_review_comments` sends that token there. When
    `pulls_url` is a malformed URI template,
    `get_pull_request_review_comments` resolves the returned promise to
    `InvalidURL` without opening a connection.
    """
    match \exhaustive\ ut.URITemplateParse(pulls_url)
    | let tpl: ut.URITemplate =>
      GetRepositoryPullRequestReviewComments._list(
        tpl.expand(ut.URITemplateVariables) + "/comments",
        _creds,
        sort,
        direction,
        since,
        per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun get_pull_request_review_comment(comment_id: I64)
    : Promise[PullRequestReviewCommentOrError]
  =>
    """
    Fetches pull request review comment `comment_id` in this repository.

    If you construct a repository or convert JSON yourself, use a trusted
    `pulls_url`; if your credentials include a token,
    `get_pull_request_review_comment` sends that token there. When `pulls_url`
    is a malformed URI template, `get_pull_request_review_comment` resolves
    the returned promise to `InvalidURL` without opening a connection.
    """
    match \exhaustive\ ut.URITemplateParse(pulls_url)
    | let tpl: ut.URITemplate =>
      GetPullRequestReviewComment._by_url(
        tpl.expand(ut.URITemplateVariables) + "/comments/" +
          comment_id.string(),
        _creds)
    | let e: ut.URITemplateParseError =>
      Promise[PullRequestReviewCommentOrError]
        .> apply(req.InvalidURL(e.message))
    end

primitive GetRepository
  """
  Fetches a single repository by owner and name.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[RepositoryOrError]
  =>
    """
    Fetches a repository by owner and repo name.
    """
    _apply_at("https://api.github.com", owner, repo, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[RepositoryOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      let u: String val = tpl.expand(vars)
      by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[RepositoryOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials)
    : Promise[RepositoryOrError]
  =>
    """
    Fetches a repository by direct API URL.
    """
    let p = Promise[RepositoryOrError]
    let r = req.ResultReceiver[Repository](p, RepositoryJSONConverter)

    req.JSONRequester.get(creds, url, r)
    p

primitive GetRepositoryLabels
  """
  Fetches labels for a repository as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    """
    Fetches labels by owner and repo name. Use `MakePerPage` to set the page
    size (GitHub defaults to 30 when `per_page` is `None`) and `next_page()`
    to fetch the next page.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
        "{/owner}{/repo}/labels")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      _ListLabels(tpl.expand(vars), creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Label] | req.RequestError)]
        .> apply(
          req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    """
    Fetches labels from a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL.
    """
    let lc = LabelJSONConverter
    let plc =
      PaginatedListJSONConverter[Label](lc)
    let p =
      Promise[(PaginatedList[Label] | req.RequestError)]
    let r = PaginatedResultReceiver[Label](p, plc)

    req.LinkedJSONRequester(creds, url, r)
    p

primitive GetOrganizationRepositories
  """
  Lists repositories in a GitHub organization as a paginated list.
  """
  fun apply(
    org: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories for `org`. Use `MakePerPage` to set the page size
    (GitHub defaults to 30 when `per_page` is `None`) and `next_page()` to
    fetch the next page. If any repository on the page is empty (with a null
    `pushed_at`), fetching that page fails with `ConversionFailed`.
    """
    _apply_at("https://api.github.com", org, creds, per_page)

  fun _apply_at(
    base_url: String,
    org: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(base_url + "/orgs{/org}/repos")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables .> set("org", org)
      _GetPaginatedRepositories(tpl.expand(vars), creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Repository] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories from a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL.
    """
    _GetPaginatedRepositories(url, creds, None)

primitive GetUserRepositories
  """
  Lists public repositories for a GitHub user as a paginated list.
  """
  fun apply(
    username: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists public repositories for `username`. Use `MakePerPage` to set the
    page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. If any repository on the page is
    empty (with a null `pushed_at`), fetching that page fails with
    `ConversionFailed`.
    """
    _apply_at("https://api.github.com", username, creds, per_page)

  fun _apply_at(
    base_url: String,
    username: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/users{/username}/repos")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables .> set("username", username)
      _GetPaginatedRepositories(tpl.expand(vars), creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Repository] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

primitive GetAuthenticatedUserRepositories
  """
  Lists repositories for the authenticated user as a paginated list.
  """
  fun apply(
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories accessible with the authenticated user's token. Use
    `MakePerPage` to set the page size (GitHub defaults to 30 when
    `per_page` is `None`) and `next_page()` to fetch the next page. If any
    repository on the page is empty (with a null `pushed_at`), fetching that
    page fails with `ConversionFailed`.
    """
    _apply_at("https://api.github.com", creds, per_page)

  fun _apply_at(
    base_url: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    _GetPaginatedRepositories(base_url + "/user/repos", creds, per_page)

primitive GetRepositoryForks
  """
  Lists forks of a GitHub repository as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists forks of the repository identified by `owner` and `repo`. Use
    `MakePerPage` to set the page size (GitHub defaults to 30 when
    `per_page` is `None`) and `next_page()` to fetch the next page. If any
    fork on the page is an empty repository (with a null `pushed_at`),
    fetching that page fails with `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/forks")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      _GetPaginatedRepositories(tpl.expand(vars), creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Repository] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

primitive GetRepositoryAssignees
  """
  Lists users who can be assigned to issues in a repository as a paginated
  list.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[User] | req.RequestError)]
  =>
    """
    Lists available assignees for the repository identified by `owner` and
    `repo`. Use `MakePerPage` to set the page size (GitHub defaults to 30
    when `per_page` is `None`) and `next_page()` to fetch the next page.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[User] | req.RequestError)]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/assignees")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      _GetPaginatedUsers(tpl.expand(vars), creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[User] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

primitive CheckRepositoryAssignee
  """
  Checks whether a user can be assigned to issues in a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    assignee: String,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    """
    Checks whether `assignee` can be assigned to issues in the repository
    identified by `owner` and `repo`. The returned promise resolves to `true`
    on HTTP 204 and `false` on HTTP 404. GitHub also returns 404 when the
    repository does not exist or is inaccessible to your credentials. Passing
    `""`, `"."`, or `".."` for `owner`, `repo`, or `assignee` fails with
    `InvalidURL` without sending a request.
    """
    _apply_at("https://api.github.com", owner, repo, assignee, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    assignee: String,
    creds: req.Credentials)
    : Promise[req.BoolOrError]
  =>
    match \exhaustive\ _AssigneeURL(base_url, owner, repo, assignee)
    | let u: String => _by_url(u, creds)
    | let e: req.InvalidURL => Promise[req.BoolOrError] .> apply(e)
    end

  fun _by_url(url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
    let p = Promise[req.BoolOrError]
    req.CheckRequester(creds, url, req.BoolResultReceiver(p))
    p

primitive _GetPaginatedRepositories
  fun apply(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    _GetPaginatedList[Repository](url, RepositoryJSONConverter, creds, per_page)

primitive _AssigneeURL
  fun apply(
    base_url: String,
    owner: String,
    repo: String,
    assignee: String)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Assignee", assignee)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/assignees{/assignee}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("assignee", assignee)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun expand_template(assignees_url: String, assignee: String)
    : (String | req.InvalidURL)
  =>
    _ExpandTemplateSegment(
      assignees_url,
      "user",
      "Assignee",
      assignee,
      "Repository assignees_url template does not accept a user")

primitive RepositoryJSONConverter
  is req.JSONConverter[Repository]
  """
  Converts a JSON object from the repositories API into a
  Repository.

  Use trusted JSON when supplying credentials with a token. Calling
  URL-backed methods on the returned `Repository` sends that token to its
  parsed API URLs. Calling `dispatch_workflow` sends the ref, inputs and
  any token to a workflow endpoint under `url`. Calling `create_dispatch`
  sends the event name, payload and any token to `url + "/dispatches"`.
  Calling `create_commit_status` sends the report and any token to the
  expanded `statuses_url`. Git reference writes send names, any target
  SHA and any token to endpoints under `url`. Annotated tag, blob and
  Git commit lookups send the object SHA and any token to endpoints
  under `url`.
  Tree lookups send the SHA or reference name and any token to an
  endpoint under `url`.
  A job rerun sends the job ID, debug logging setting and any token to
  an endpoint under `url`.
  Release notes previews send tag names, any supplied options and any
  token to an endpoint under `releases_url`.
  Deleting a workflow artifact or Actions cache sends the ID and any
  token to an endpoint under `url`. Code that receives the repository
  can use its stored credentials to delete artifacts or caches.
  The `create_git_commit` method sends the message, tree and parent
  SHAs, any identities, signature and token to `url + "/git/commits"`.
  The `create_git_tree` method sends the changes, any base tree SHA and
  any token to `url + "/git/trees"`.
  The `create_git_blob` method sends the content and any token to
  `url + "/git/blobs"`.
  The `create_git_tag` method sends the tag name, message, target type
  and SHA, any tagger details and any token to `url + "/git/tags"`.
  File writes send the path, commit message, any branch and any token
  to an endpoint under `url`. Creation and replacement send file contents.
  Replacement and deletion send the old blob SHA. Code that receives the
  repository can use its credentials to create, replace or delete files.
  The `set_topics` method sends topic names and any token to an endpoint
  under `url`. Code that receives the repository can use its credentials
  to replace or clear all topics.
  The `get_issue_events` method sends any token to `url + "/issues/events"`.
  If you request another page, the request sends the token to the
  corresponding `Link` target. Users and any issue in an event
  retain the credentials.
  The `get_permission` and `is_collaborator` methods send the login
  and any token to endpoints under `url`.
  Use read-only credentials for inspection.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials)
    : Repository ?
  =>
    """
    Converts a JSON object into a Repository.
    """
    let id = json("id").as_i64()?
    let node_id = json("node_id").as_string()?
    let name = json("name").as_string()?
    let full_name = json("full_name").as_string()?
    let description =
      JSONNavUtil.string_or_none(json("description"))?
    let owner =
      UserJSONConverter(json("owner"), creds)?
    let private = json("private").as_bool()?
    let fork = json("fork").as_bool()?
    let created_at = json("created_at").as_string()?
    let pushed_at = json("pushed_at").as_string()?
    let updated_at = json("updated_at").as_string()?
    let homepage =
      JSONNavUtil.string_or_none(json("homepage"))?
    let default_branch =
      json("default_branch").as_string()?
    let organization_json = json("organization")
    let organization =
      if _JSONAbsentOrNull(organization_json) then
        None
      else
        UserJSONConverter(organization_json, creds)?
      end

    let size = json("size").as_i64()?
    let forks = json("forks").as_i64()?
    let forks_count = json("forks_count").as_i64()?
    let network_count_json = json("network_count")
    let network_count =
      if _JSONAbsentOrNull(network_count_json) then
        None
      else
        network_count_json.as_i64()?
      end
    let open_issues = json("open_issues").as_i64()?
    let open_issues_count =
      json("open_issues_count").as_i64()?
    let stargazers_count =
      json("stargazers_count").as_i64()?
    let subscribers_count_json = json("subscribers_count")
    let subscribers_count =
      if _JSONAbsentOrNull(subscribers_count_json) then
        None
      else
        subscribers_count_json.as_i64()?
      end
    let watchers = json("watchers").as_i64()?
    let watchers_count =
      json("watchers_count").as_i64()?
    let language =
      JSONNavUtil.string_or_none(json("language"))?
    let license_json = json("license")
    let license =
      if _JSONAbsentOrNull(license_json) then
        None
      else
        LicenseJSONConverter(license_json, creds)?
      end

    let archived = json("archived").as_bool()?
    let disabled = json("disabled").as_bool()?
    let has_issues = json("has_issues").as_bool()?
    let has_pages = json("has_pages").as_bool()?
    let has_projects = json("has_projects").as_bool()?
    let has_wiki = json("has_wiki").as_bool()?

    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let archive_url =
      json("archive_url").as_string()?
    let assignees_url =
      json("assignees_url").as_string()?
    let blobs_url = json("blobs_url").as_string()?
    let branches_url =
      json("branches_url").as_string()?
    let comments_url =
      json("comments_url").as_string()?
    let commits_url =
      json("commits_url").as_string()?
    let compare_url =
      json("compare_url").as_string()?
    let contents_url =
      json("contents_url").as_string()?
    let contributors_url =
      json("contributors_url").as_string()?
    let deployments_url =
      json("deployments_url").as_string()?
    let downloads_url =
      json("downloads_url").as_string()?
    let events_url = json("events_url").as_string()?
    let forks_url = json("forks_url").as_string()?
    let git_commits_url =
      json("git_commits_url").as_string()?
    let git_refs_url =
      json("git_refs_url").as_string()?
    let git_tags_url =
      json("git_tags_url").as_string()?
    let issue_comment_url =
      json("issue_comment_url").as_string()?
    let issue_events_url =
      json("issue_events_url").as_string()?
    let issues_url = json("issues_url").as_string()?
    let keys_url = json("keys_url").as_string()?
    let labels_url = json("labels_url").as_string()?
    let languages_url =
      json("languages_url").as_string()?
    let merges_url = json("merges_url").as_string()?
    let milestones_url =
      json("milestones_url").as_string()?
    let notifications_url =
      json("notifications_url").as_string()?
    let pulls_url = json("pulls_url").as_string()?
    let releases_url =
      json("releases_url").as_string()?
    let stargazers_url =
      json("stargazers_url").as_string()?
    let statuses_url =
      json("statuses_url").as_string()?
    let subscribers_url =
      json("subscribers_url").as_string()?
    let subscription_url =
      json("subscription_url").as_string()?
    let tags_url = json("tags_url").as_string()?
    let trees_url = json("trees_url").as_string()?

    let clone_url = json("clone_url").as_string()?
    let git_url = json("git_url").as_string()?
    let mirror_url =
      JSONNavUtil.string_or_none(json("mirror_url"))?
    let ssh_url = json("ssh_url").as_string()?
    let svn_url = json("svn_url").as_string()?

    Repository(
      creds,
      id,
      node_id,
      name,
      full_name,
      description,
      owner,
      private,
      fork,
      created_at,
      pushed_at,
      updated_at,
      homepage,
      default_branch,
      organization,
      size,
      forks,
      forks_count,
      network_count,
      open_issues,
      open_issues_count,
      stargazers_count,
      subscribers_count,
      watchers,
      watchers_count,
      language,
      license,
      archived,
      disabled,
      has_issues,
      has_pages,
      has_projects,
      has_wiki,
      url,
      html_url,
      archive_url,
      assignees_url,
      blobs_url,
      branches_url,
      comments_url,
      commits_url,
      compare_url,
      contents_url,
      contributors_url,
      deployments_url,
      downloads_url,
      events_url,
      forks_url,
      git_commits_url,
      git_refs_url,
      git_tags_url,
      issue_comment_url,
      issue_events_url,
      issues_url,
      keys_url,
      labels_url,
      languages_url,
      merges_url,
      milestones_url,
      notifications_url,
      pulls_url,
      releases_url,
      stargazers_url,
      statuses_url,
      subscribers_url,
      subscription_url,
      tags_url,
      trees_url,
      clone_url,
      git_url,
      mirror_url,
      ssh_url,
      svn_url)
