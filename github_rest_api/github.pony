use "promises"
use req = "request"

type RepositoryOrError is (Repository | req.RequestError)

class val GitHub
  """
  Entry point for all GitHub REST API operations. Holds credentials and
  authentication context used to issue requests. Each method corresponds to a
  top-level API operation; returned models provide convenience methods for
  further related calls.
  """
  let _creds: req.Credentials

  new val create(creds: req.Credentials) =>
    _creds = creds

  fun get_user(username: String): Promise[UserOrError] =>
    """
    Looks up a GitHub account by login.
    """
    GetUser(username, _creds)

  fun get_user_by_id(account_id: I64): Promise[UserOrError] =>
    """
    Looks up a GitHub account by numeric ID.
    """
    GetUserByID(account_id, _creds)

  fun get_authenticated_user(): Promise[UserOrError] =>
    """
    Fetches the account for a user token, such as a personal access token.
    """
    GetAuthenticatedUser(_creds)

  fun get_authenticated_user_followers(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[User] | req.RequestError)]
  =>
    """
    Lists the followers of the authenticated user.
    """
    GetAuthenticatedUserFollowers(_creds, per_page)

  fun get_authenticated_user_following(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[User] | req.RequestError)]
  =>
    """
    Lists the accounts the authenticated user follows.
    """
    GetAuthenticatedUserFollowing(_creds, per_page)

  fun get_repo(owner: String, repo: String)
    : Promise[RepositoryOrError]
  =>
    """
    Fetches a repository by owner and name.
    """
    GetRepository(owner, repo, _creds)

  fun get_org_issue_fields(org: String)
    : Promise[OrganizationIssueFieldsOrError]
  =>
    """
    List the organization's issue fields and their available options.
    See `GetOrganizationIssueFields` for token permissions.
    """
    GetOrganizationIssueFields(org, _creds)

  fun get_org_repos(
    org: String,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories in a GitHub organization. Use `MakePerPage` to set
    the page size (GitHub defaults to 30 when `per_page` is `None`). If any
    repository on the page is empty (with a null `pushed_at`), fetching that
    page fails with `ConversionFailed`.
    """
    GetOrganizationRepositories(org, _creds, per_page)

  fun get_authenticated_user_repos(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories accessible with the authenticated user's token. Use
    `MakePerPage` to set the page size (GitHub defaults to 30 when
    `per_page` is `None`). If any repository on the page is empty (with a
    null `pushed_at`), fetching that page fails with `ConversionFailed`.
    """
    GetAuthenticatedUserRepositories(_creds, per_page)

  fun get_authenticated_user_starred_repos(per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    """
    Lists repositories starred by the authenticated user. Use `MakePerPage` to
    set the page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. If any repository on the page is
    empty (with a null `pushed_at`), fetching that page fails with
    `ConversionFailed`.
    """
    _get_authenticated_user_starred_repos_at(
      "https://api.github.com", per_page)

  fun _get_authenticated_user_starred_repos_at(
    base_url: String,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Repository] | req.RequestError)]
  =>
    GetAuthenticatedUserStarredRepositories._apply_at(
      base_url, _creds, per_page)

  fun get_gist(gist_id: String): Promise[GistOrError] =>
    """
    Fetches a single gist by its ID.
    """
    GetGist(gist_id, _creds)

  fun create_gist(files: Array[(String, String)] val,
    description: (String | None) = None,
    is_public: Bool = false): Promise[GistOrError]
  =>
    """
    Creates a new gist with the given files. Each entry in `files` is a
    (filename, content) pair.
    """
    CreateGist(files, _creds, description, is_public)

  fun get_user_gists()
    : Promise[(PaginatedList[Gist] | req.RequestError)]
  =>
    """
    Lists the authenticated user's gists.
    """
    GetUserGists(_creds)

  fun get_public_gists()
    : Promise[(PaginatedList[Gist] | req.RequestError)]
  =>
    """
    Lists public gists.
    """
    GetPublicGists(_creds)

  fun get_starred_gists()
    : Promise[(PaginatedList[Gist] | req.RequestError)]
  =>
    """
    Lists the authenticated user's starred gists.
    """
    GetStarredGists(_creds)

  fun get_username_gists(username: String)
    : Promise[(PaginatedList[Gist] | req.RequestError)]
  =>
    """
    Lists a specific user's public gists.
    """
    GetUsernameGists(username, _creds)

