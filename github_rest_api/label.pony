use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type LabelOrError is (Label | req.RequestError)
  """
  Fetching, creating, or updating a label returns a `Label` on success or a
  `RequestError` on failure.
  """

class val Label
  """
  A label on a GitHub repository, with its name, color, and description.
  You can update or delete a label through its methods.

  If you construct a label or convert JSON yourself, use a trusted `url`. If
  your credentials include a token, calling `update` or `delete` sends it to
  `url`.
  """
  let _creds: req.Credentials
  let id: I64
  let node_id: String
  let url: String
  let name: String
  let color: String
  let default: Bool
  let description: (String | None)

  new val create(
    creds: req.Credentials,
    id': I64,
    node_id': String,
    url': String,
    name': String,
    color': String,
    default': Bool,
    description': (String | None))
  =>
    _creds = creds
    id = id'
    node_id = node_id'
    url = url'
    name = name'
    color = color'
    default = default'
    description = description'

  fun update(
    new_name: (String | None) = None,
    new_color: (String | None) = None,
    new_description: (String | None) = None)
    : Promise[LabelOrError]
  =>
    """
    Updates this label across the entire repository, including every issue and
    pull request carrying it, even if this `Label` came from an `Issue` or
    `PullRequest`. On success, the promise resolves to a new `Label`, and the
    original object stays unchanged. Renaming changes the label's `url`, so
    subsequent `update` or `delete` calls on the original `Label` still target
    the old name; use the returned `Label` for follow-up calls. Passing `None`
    omits a field; omitting all fields sends `{}`. Passing an empty string
    sends `""` instead of omitting the field. Pass `new_color` as a
    6-character hex code without `#`. See `UpdateLabel` for details on
    `ConversionFailed`.
    """
    UpdateLabel.by_url(url, _creds, new_name, new_color, new_description)

  fun delete(): Promise[req.DeletedOrError] =>
    """
    Permanently deletes this label from the entire repository, removing it
    from every issue and pull request, even if this `Label` came from
    `Issue.labels`, `PullRequest.labels`, `Issue.get_labels()`, or
    `GetIssueLabels`. To detach labels from a single issue without deleting
    the repository label, use `Issue.remove_all_labels()` or
    `Issue.update(where new_labels = ...)`.
    """
    DeleteLabel.by_url(url, name, _creds)

primitive GetLabel
  """
  Fetches a single label from a repository by name.
  """
  fun apply(
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials)
    : Promise[LabelOrError]
  =>
    """
    Fetches the label named `name` from the repository identified by `owner`
    and `repo`. Passing `""`, `"."`, or `".."` for `name` fails with
    `InvalidURL` without sending a request.
    """
    _apply_at("https://api.github.com", owner, repo, name, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials)
    : Promise[LabelOrError]
  =>
    match \exhaustive\ _LabelURL(base_url, owner, repo, name)
    | let u: String => by_url(u, creds)
    | let e: req.InvalidURL => Promise[LabelOrError] .> apply(e)
    end

  fun by_url(url: String, creds: req.Credentials): Promise[LabelOrError] =>
    """
    Fetches a label from a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL.
    """
    let p = Promise[LabelOrError]
    let r = req.ResultReceiver[Label](p, LabelJSONConverter)
    req.JSONRequester.get(creds, url, r)
    p

primitive UpdateLabel
  """
  Updates an existing label on a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials,
    new_name: (String | None) = None,
    color: (String | None) = None,
    description: (String | None) = None)
    : Promise[LabelOrError]
  =>
    """
    Updates the label named `name`. Passing `""`, `"."`, or `".."` for `name`
    fails with `InvalidURL` without sending a request. For `new_name`,
    `color`, and `description`, passing `None` omits the field so GitHub keeps
    its current value (omitting all three sends `{}`), and passing `""` sends
    `""` instead of omitting the field. Pass `color` as a 6-character
    hexadecimal color code without `#`.

    If you get `ConversionFailed`, check GitHub before retrying. GitHub may
    have accepted the write.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      name,
      creds,
      new_name,
      color,
      description)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials,
    new_name: (String | None) = None,
    color: (String | None) = None,
    description: (String | None) = None)
    : Promise[LabelOrError]
  =>
    match \exhaustive\ _LabelURL(base_url, owner, repo, name)
    | let u: String => by_url(u, creds, new_name, color, description)
    | let e: req.InvalidURL => Promise[LabelOrError] .> apply(e)
    end

  fun by_url(
    url: String,
    creds: req.Credentials,
    new_name: (String | None) = None,
    color: (String | None) = None,
    description: (String | None) = None)
    : Promise[LabelOrError]
  =>
    """
    Updates a label at a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL.
    """
    let p = Promise[LabelOrError]
    let r = req.ResultReceiver[Label](p, LabelJSONConverter)
    var obj = JSONObject
    match new_name
    | let value: String => obj = obj.update("new_name", value)
    end
    match color
    | let value: String => obj = obj.update("color", value)
    end
    match description
    | let value: String => obj = obj.update("description", value)
    end
    let json = obj.print()
    req.JSONRequester.patch(creds, url, consume json, r)
    p

primitive CreateLabel
  """
  Creates a new label on a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials,
    color: (String | None) = None,
    description: (String | None) = None
  ): Promise[LabelOrError]
  =>
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      name,
      creds,
      color,
      description)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials,
    color: (String | None) = None,
    description: (String | None) = None
  ): Promise[LabelOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
      "{/owner}{/repo}/labels")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      let u: String val = tpl.expand(vars)
      by_url(u, name, creds, color, description)
    | let e: ut.URITemplateParseError =>
      Promise[LabelOrError] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    name: String,
    creds: req.Credentials,
    color: (String | None) = None,
    description: (String | None) = None
  ): Promise[LabelOrError]
  =>
    """
    Creates a label at a trusted API URL. If your credentials include a token,
    `by_url` sends it to that URL.
    """
    let p = Promise[LabelOrError]
    let r = req.ResultReceiver[Label](p, LabelJSONConverter)

    var obj = JSONObject.update("name", name)
    match color
    | let c: String => obj = obj.update("color", c)
    end
    match description
    | let d: String =>
      obj = obj.update("description", d)
    end
    let json = obj.print()
    req.JSONRequester.post(
      creds, url, consume json, r)
    p

primitive DeleteLabel
  """
  Deletes a label from a repository.
  """
  fun apply(
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials): Promise[req.DeletedOrError]
  =>
    """
    Deletes the label named `name` from the repository identified by `owner`
    and `repo`. Passing `""`, `"."`, or `".."` for `name` fails with
    `InvalidURL` without sending a request.
    """
    _apply_at("https://api.github.com", owner, repo, name, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    name: String,
    creds: req.Credentials): Promise[req.DeletedOrError]
  =>
    match \exhaustive\ _LabelURL(base_url, owner, repo, name)
    | let u: String => by_url(u, name, creds)
    | let e: req.InvalidURL => Promise[req.DeletedOrError] .> apply(e)
    end

  fun by_url(
    url: String,
    name: String,
    creds: req.Credentials): Promise[req.DeletedOrError]
  =>
    """
    Deletes a label at a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL.
    """
    let p = Promise[req.DeletedOrError]
    let r = req.DeletedResultReceiver(p)

    req.NoContentRequester.delete(creds, url, r)
    p

primitive GetIssueLabels
  """
  Lists the labels on an issue or pull request as a paginated list.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    """
    Lists the labels on issue or pull request `number`. Use `MakePerPage` to
    set the page size (GitHub defaults to 30 when `per_page` is `None`) and
    `next_page()` to fetch the next page. Pull request numbers also work
    because GitHub treats pull requests as issues for labels.

    Each returned `Label` is a repository label: calling `update` or `delete`
    on it edits or permanently deletes the label across the entire repository,
    not just on that issue or pull request.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    match \exhaustive\ _IssueLabelsURL(base_url, owner, repo, number)
    | let u: String => _ListLabels(u, creds, per_page)
    | let e: ut.URITemplateParseError =>
      Promise[(PaginatedList[Label] | req.RequestError)]
        .> apply(req.InvalidURL(e.message))
    end

primitive RemoveAllIssueLabels
  """
  Removes all labels from an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Removes every label from issue or pull request `number`. Passing a pull
    request number removes labels from that pull request. To skip pull
    requests, fetch the issue and check `issue.pull_request is None` first.
    """
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    match \exhaustive\ _IssueLabelsURL(base_url, owner, repo, number)
    | let u: String => by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[req.DeletedOrError] .> apply(req.InvalidURL(e.message))
    end

  fun by_url(url: String, creds: req.Credentials)
    : Promise[req.DeletedOrError]
  =>
    """
    Removes all labels at a trusted API URL. If your credentials include a
    token, `by_url` sends it to that URL.
    """
    let p = Promise[req.DeletedOrError]
    req.NoContentRequester.delete(creds, url, req.DeletedResultReceiver(p))
    p

primitive _ListLabels
  fun apply(
    url: String,
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[Label] | req.RequestError)]
  =>
    let target =
      match \exhaustive\ per_page
      | let size: PerPage =>
        url + req.QueryParams([("per_page", size().string())])
      | None => url
      end
    GetRepositoryLabels.by_url(target, creds)

primitive _ValidLabelName
  fun apply(name: String): Bool =>
    (name != "") and (name != ".") and (name != "..")

primitive _LabelURL
  fun apply(
    base_url: String,
    owner: String,
    repo: String,
    name: String)
    : (String | req.InvalidURL)
  =>
    if not _ValidLabelName(name) then
      return req.InvalidURL("Label name cannot be empty, \".\", or \"..\"")
    end
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/labels{/name}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("name", name)
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun expand_template(
    labels_url: String,
    name: String)
    : (String | req.InvalidURL)
  =>
    if not _ValidLabelName(name) then
      return req.InvalidURL("Label name cannot be empty, \".\", or \"..\"")
    end
    match \exhaustive\ ut.URITemplateParse(labels_url)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables .> set("name", name)
      let expanded: String val = tpl.expand(vars)
      let unexpanded: String val = tpl.expand(ut.URITemplateVariables)
      if expanded == unexpanded then
        return req.InvalidURL(
          "Repository labels_url template does not accept a label name")
      end
      expanded
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

primitive _IssueLabelsURL
  fun apply(
    base_url: String,
    owner: String,
    repo: String,
    number: I64)
    : (String | ut.URITemplateParseError)
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos{/owner}{/repo}/issues{/number}/labels")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      tpl.expand(vars)
    | let e: ut.URITemplateParseError => e
    end

primitive LabelJSONConverter is req.JSONConverter[Label]
  """
  Converts a JSON object into a Label.

  Use trusted JSON when supplying credentials with a token. Calling `update`
  or `delete` on the returned `Label` sends that token to the parsed `url`.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials): Label ?
  =>
    """
    Builds a Label from its JSON representation.
    """
    let id = json("id").as_i64()?
    let node_id = json("node_id").as_string()?
    let url = json("url").as_string()?
    let name = json("name").as_string()?
    let color = json("color").as_string()?
    let default = json("default").as_bool()?
    let description =
      JSONNavUtil.string_or_none(json("description"))?

    Label(
      creds,
      id,
      node_id,
      url,
      name,
      color,
      default,
      description)
