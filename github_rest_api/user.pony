use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type UserOrError is (User | req.RequestError)
  """
  A user lookup returns a `User` on success or a `RequestError` on failure.
  """

class val User
  """
  A GitHub user account. Contains the user's login, profile URLs, and account
  metadata. The `user_type` field corresponds to the `"type"` key in the
  GitHub JSON response (renamed because `type` is a Pony keyword).
  `gravatar_id` is `None` when its value is null.
  """
  let _creds: req.Credentials
  let login: String
  let id: I64
  let node_id: String
  let avatar_url: String
  let gravatar_id: (String | None)
  let url: String
  let html_url: String
  let followers_url: String
  let following_url: String
  let gists_url: String
  let starred_url: String
  let subscriptions_url: String
  let organizations_url: String
  let repos_url: String
  let events_url: String
  let received_events_url: String
  let user_type: String
  let site_admin: Bool

  new val create(creds: req.Credentials,
    login': String,
    id': I64,
    node_id': String,
    avatar_url': String,
    gravatar_id': (String | None),
    url': String,
    html_url': String,
    followers_url': String,
    following_url': String,
    gists_url': String,
    starred_url': String,
    subscriptions_url': String,
    organizations_url': String,
    repos_url': String,
    events_url': String,
    received_events_url': String,
    user_type': String,
    site_admin': Bool)
  =>
    _creds = creds
    login = login'
    id = id'
    node_id = node_id'
    avatar_url = avatar_url'
    gravatar_id = gravatar_id'
    url = url'
    html_url = html_url'
    followers_url = followers_url'
    following_url = following_url'
    gists_url = gists_url'
    starred_url = starred_url'
    subscriptions_url = subscriptions_url'
    organizations_url = organizations_url'
    repos_url = repos_url'
    events_url = events_url'
    received_events_url = received_events_url'
    user_type = user_type'
    site_admin = site_admin'

primitive GetUser
  """
  Looks up a GitHub account by login.
  """
  fun apply(username: String, creds: req.Credentials): Promise[UserOrError] =>
    """
    Returns the account fields in `User`. Additional profile fields such as
    the bio and email address are unavailable.
    """
    _apply_at("https://api.github.com", username, creds)

  fun _apply_at(
    base_url: String,
    username: String,
    creds: req.Credentials)
    : Promise[UserOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(base_url + "/users{/username}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("username", username)
      GetUser.by_url(tpl.expand(vars), creds)
    | let e: ut.URITemplateParseError =>
      Promise[UserOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials): Promise[UserOrError] =>
    """
    Fetches a user from a trusted API URL. The request includes the token
    in `creds` if present.
    """
    let p = Promise[UserOrError]
    let r = req.ResultReceiver[User](p, UserJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

primitive GetUserByID
  """
  Looks up a GitHub account by numeric ID.
  """
  fun apply(account_id: I64, creds: req.Credentials): Promise[UserOrError] =>
    """
    Returns the account fields in `User`. Additional profile fields such as
    the bio and email address are unavailable.
    """
    _apply_at("https://api.github.com", account_id, creds)

  fun _apply_at(
    base_url: String,
    account_id: I64,
    creds: req.Credentials)
    : Promise[UserOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(base_url + "/user{/account_id}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("account_id", account_id.string())
      GetUser.by_url(tpl.expand(vars), creds)
    | let e: ut.URITemplateParseError =>
      Promise[UserOrError] .> apply(req.InvalidURL(e.message))
    end

primitive GetAuthenticatedUser
  """
  Fetches the account for a user token, such as a personal access token.
  """
  fun apply(creds: req.Credentials): Promise[UserOrError] =>
    """
    Returns the account fields in `User`. Additional profile fields such as
    the bio and email address are unavailable.
    """
    _apply_at("https://api.github.com", creds)

  fun _apply_at(
    base_url: String,
    creds: req.Credentials)
    : Promise[UserOrError]
  =>
    GetUser.by_url(base_url + "/user", creds)

primitive UserJSONConverter is req.JSONConverter[User]
  """
  Converts a JSON object into a User.
  """
  fun apply(json: JSONNav, creds: req.Credentials): User ? =>
    """
    Parses the JSON representation of a user account.
    """
    let login = json("login").as_string()?
    let id = json("id").as_i64()?
    let node_id = json("node_id").as_string()?
    let avatar_url = json("avatar_url").as_string()?
    let gravatar_id = JSONNavUtil.string_or_none(json("gravatar_id"))?
    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let followers_url = json("followers_url").as_string()?
    let following_url = json("following_url").as_string()?
    let gists_url = json("gists_url").as_string()?
    let starred_url = json("starred_url").as_string()?
    let subscriptions_url = json("subscriptions_url").as_string()?
    let organizations_url = json("organizations_url").as_string()?
    let repos_url = json("repos_url").as_string()?
    let events_url = json("events_url").as_string()?
    let received_events_url =
      json("received_events_url").as_string()?
    let user_type = json("type").as_string()?
    let site_admin = json("site_admin").as_bool()?

    User(
      creds,
      login,
      id,
      node_id,
      avatar_url,
      gravatar_id,
      url,
      html_url,
      followers_url,
      following_url,
      gists_url,
      starred_url,
      subscriptions_url,
      organizations_url,
      repos_url,
      events_url,
      received_events_url,
      user_type,
      site_admin)
