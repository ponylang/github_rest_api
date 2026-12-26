use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type RequestedReviewersOrError is (RequestedReviewers | req.RequestError)
  """
  The result of fetching outstanding review requests for a pull request.
  """

class val RequestedTeam
  """
  A team that GitHub lists as a requested reviewer. Use its `slug` when
  requesting or removing a team review.
  """
  let id: I64
  let node_id: String
  let name: String
  let slug: String
  let url: String
  let html_url: String

  new val create(
    id': I64,
    node_id': String,
    name': String,
    slug': String,
    url': String,
    html_url': String)
  =>
    """
    Records the team's identity, API URL and web URL.
    """
    id = id'
    node_id = node_id'
    name = name'
    slug = slug'
    url = url'
    html_url = html_url'

primitive RequestedTeamJSONConverter is req.JSONConverter[RequestedTeam]
  """
  Converts one entry from the list of requested teams.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RequestedTeam ? =>
    """
    Requires all six fields of `RequestedTeam`.
    """
    RequestedTeam(
      json("id").as_i64()?,
      json("node_id").as_string()?,
      json("name").as_string()?,
      json("slug").as_string()?,
      json("url").as_string()?,
      json("html_url").as_string()?)

class val RequestedReviewers
  """
  The users and teams with outstanding review requests. GitHub removes
  reviewers from this list when they submit a review. Use
  `GetPullRequestReviews` to read the reviews themselves.
  """
  let users: Array[User] val
  let teams: Array[RequestedTeam] val

  new val create(users': Array[User] val, teams': Array[RequestedTeam] val) =>
    """
    Preserves the order of each input array.
    """
    users = users'
    teams = teams'

primitive RequestedReviewersJSONConverter is
  req.JSONConverter[RequestedReviewers]
  """
  Converts GitHub's response to a request for outstanding reviewers.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RequestedReviewers ? =>
    """
    Requires both arrays. A malformed user or team fails the whole conversion.
    """
    let users = recover trn Array[User] end
    for u in json("users").as_array()?.values() do
      users.push(UserJSONConverter(JSONNav(u), creds)?)
    end
    let teams = recover trn Array[RequestedTeam] end
    for t in json("teams").as_array()?.values() do
      teams.push(RequestedTeamJSONConverter(JSONNav(t), creds)?)
    end
    RequestedReviewers(consume users, consume teams)

primitive _RequestedReviewersURL
  fun apply(base_url: String, owner: String, repo: String, number: I64)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/pulls{/number}/requested_reviewers")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

primitive GetRequestedReviewers
  """
  Fetches outstanding review requests for a pull request.
  """
  fun apply(owner: String, repo: String, number: I64, creds: req.Credentials)
    : Promise[RequestedReviewersOrError]
  =>
    """
    Returns the users and teams in one response. An empty string, `.` or
    `..` for `owner` or `repo` causes `InvalidURL` before a connection opens.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[RequestedReviewersOrError]
  =>
    match \exhaustive\ _RequestedReviewersURL(base_url, owner, repo, number)
    | let url: String => _get(url, creds)
    | let e: req.InvalidURL => Promise[RequestedReviewersOrError] .> apply(e)
    end

  fun _get(url: String, creds: req.Credentials)
    : Promise[RequestedReviewersOrError]
  =>
    let p = Promise[RequestedReviewersOrError]
    let r =
      req.ResultReceiver[RequestedReviewers](p, RequestedReviewersJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

type _ReviewerOperation is
  ( RequestPullRequestReviewers
  | RerequestPullRequestReviewers
  | RemoveRequestedReviewers )

primitive _ReviewerWrite
  fun apply(
    url: String,
    operation: _ReviewerOperation,
    reviewers: Array[String] val,
    creds: req.Credentials,
    team_reviewers: (Array[String] val | None))
    : Promise[PullRequestOrError]
  =>
    var obj = JSONObject.update("reviewers", _StringArrayJSON(reviewers))
    match team_reviewers
    | let teams: Array[String] val =>
      obj = obj.update("team_reviewers", _StringArrayJSON(teams))
    end
    let p = Promise[PullRequestOrError]
    let r = req.ResultReceiver[PullRequest](p, PullRequestJSONConverter)
    match \exhaustive\ operation
    | RequestPullRequestReviewers =>
      req.JSONRequester.post(creds, url, obj.print(), r)
    | RerequestPullRequestReviewers =>
      req.JSONRequester.post(creds, url + "/rerequest", obj.print(), r)
    | RemoveRequestedReviewers =>
      req.JSONRequester.delete_with_body(creds, url, obj.print(), r)
    end
    p

primitive RequestPullRequestReviewers
  """
  Request reviews from users or teams.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    reviewers: Array[String] val,
    creds: req.Credentials,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    GitHub sends notifications. Pass logins in `reviewers` and team slugs
    in `team_reviewers`. For teams alone, pass an empty array of logins.
    GitHub validates the recipients. An empty string, `.` or `..` for
    `owner` or `repo` causes `InvalidURL` before a connection opens.

    Returns the pull request. Call `get_requested_reviewers` to read the
    outstanding requests. Check recent reviews too before retrying. GitHub
    can accept the change even if a null base user causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      reviewers,
      creds,
      team_reviewers)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    reviewers: Array[String] val,
    creds: req.Credentials,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    match \exhaustive\ _RequestedReviewersURL(base_url, owner, repo, number)
    | let url: String =>
      _ReviewerWrite(url, this, reviewers, creds, team_reviewers)
    | let e: req.InvalidURL => Promise[PullRequestOrError] .> apply(e)
    end

primitive RerequestPullRequestReviewers
  """
  Request another review from users or teams.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    reviewers: Array[String] val,
    creds: req.Credentials,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    GitHub sends notifications. Pass logins in `reviewers` and team slugs
    in `team_reviewers`. For teams alone, pass an empty array of logins.
    GitHub validates the recipients. An empty string, `.` or `..` for
    `owner` or `repo` causes `InvalidURL` before a connection opens.

    Returns the pull request. Call `get_requested_reviewers` to read the
    outstanding requests. Check recent reviews too before retrying. GitHub
    can accept the change even if a null base user causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      reviewers,
      creds,
      team_reviewers)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    reviewers: Array[String] val,
    creds: req.Credentials,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    match \exhaustive\ _RequestedReviewersURL(base_url, owner, repo, number)
    | let url: String =>
      _ReviewerWrite(url, this, reviewers, creds, team_reviewers)
    | let e: req.InvalidURL => Promise[PullRequestOrError] .> apply(e)
    end

primitive RemoveRequestedReviewers
  """
  Remove outstanding review requests for users or teams.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    reviewers: Array[String] val,
    creds: req.Credentials,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    """
    Submitted reviews stay intact. Pass logins in `reviewers` and team slugs
    in `team_reviewers`. For teams alone, pass an empty array of logins.
    GitHub validates the recipients. An empty string, `.` or `..` for
    `owner` or `repo` causes `InvalidURL` before a connection opens.

    Returns the pull request. Call `get_requested_reviewers` to read the
    outstanding requests. Check GitHub before retrying. GitHub can accept
    the change even if a null base user causes `ConversionFailed`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      number,
      reviewers,
      creds,
      team_reviewers)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    reviewers: Array[String] val,
    creds: req.Credentials,
    team_reviewers: (Array[String] val | None) = None)
    : Promise[PullRequestOrError]
  =>
    match \exhaustive\ _RequestedReviewersURL(base_url, owner, repo, number)
    | let url: String =>
      _ReviewerWrite(url, this, reviewers, creds, team_reviewers)
    | let e: req.InvalidURL => Promise[PullRequestOrError] .> apply(e)
    end
