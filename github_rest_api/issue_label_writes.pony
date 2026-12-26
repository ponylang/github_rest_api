use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type IssueLabelsOrError is (Array[Label] val | req.RequestError)
  """
  The result of changing label assignments on an issue or pull request.
  The array holds repository labels. Calling `delete` on one of them
  permanently deletes the label across the repository. Use
  `RemoveIssueLabel` to detach it from just one issue.

  Check the assignments on GitHub before retrying a failed request. A
  change can succeed even if the client cannot read the response.
  """

primitive _IssueLabelTarget
  fun apply(base_url: String, owner: String, repo: String, number: I64)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ _IssueLabelsURL(base_url, owner, repo, number)
    | let url: String => url
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun collection(template: String): (String | req.InvalidURL) =>
    match \exhaustive\ ut.URITemplateParse(template)
    | let tpl: ut.URITemplate => tpl.expand(ut.URITemplateVariables)
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun single(
    template: String,
    repository_url: String,
    number: I64,
    name: String)
    : (String | req.InvalidURL)
  =>
    // DELETE on the collection clears all assignments. DELETE on a repository
    // label removes it from the entire repository. Both templates can end
    // in /issues/<number>/labels{/name}, so check the whole URL.
    let expected: String =
      repository_url + "/issues/" + number.string() + "/labels{/name}"
    if (template != expected) or repository_url.contains("{") or
      repository_url.contains("?") or repository_url.contains("#")
    then
      return req.InvalidURL(
        "Expected repository_url followed by /issues/" + number.string() +
          "/labels{/name} without a query, fragment or other variables")
    end
    expand(template, name)

  fun expand(template: String, name: String): (String | req.InvalidURL) =>
    _ExpandTemplateSegment(
      template,
      "name",
      "Label name",
      name,
      "Issue labels_url template does not accept a label name")

primitive _IssueLabelsJSON is req.JSONConverter[Array[Label] val]
  fun apply(json: JSONNav, creds: req.Credentials): Array[Label] val ? =>
    let labels = recover trn Array[Label] end
    for item in json.as_array()?.values() do
      labels.push(LabelJSONConverter(JSONNav(item), creds)?)
    end
    consume labels

primitive AddIssueLabels
  """
  Adds labels to an issue or pull request without removing other labels.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    """
    Supply at least one label name. GitHub validates the names.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    Check the assignments before retrying a failed request. GitHub can
    accept the change even if the response fails to convert.
    """
    _apply_at("https://api.github.com", owner, repo, number, names, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    _send(_IssueLabelTarget(base_url, owner, repo, number), names, creds)

  fun _send(
    target: (String | req.InvalidURL),
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    let p = Promise[IssueLabelsOrError]
    match \exhaustive\ target
    | let url: String =>
      let r = req.ResultReceiver[Array[Label] val](p, _IssueLabelsJSON)
      let body: String =
        JSONObject.update("labels", _StringArrayJSON(names)).print()
      req.JSONRequester.post_ok(creds, url, body, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive SetIssueLabels
  """
  Replaces the labels on an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    """
    This removes assignments for every label you omit. An empty array can
    clear the set. Use `RemoveAllIssueLabels` to clear it explicitly.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    Check the assignments before retrying a failed request. GitHub can
    accept the change even if the response fails to convert.
    """
    _apply_at("https://api.github.com", owner, repo, number, names, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    _send(_IssueLabelTarget(base_url, owner, repo, number), names, creds)

  fun _send(
    target: (String | req.InvalidURL),
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    let p = Promise[IssueLabelsOrError]
    match \exhaustive\ target
    | let url: String =>
      let r = req.ResultReceiver[Array[Label] val](p, _IssueLabelsJSON)
      let body: String =
        JSONObject.update("labels", _StringArrayJSON(names)).print()
      req.JSONRequester.put(creds, url, body, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive RemoveIssueLabel
  """
  Detaches one label from an issue or pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    name: String,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    """
    The label remains available in the repository. The name must not be
    empty, `.` or `..`.
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    Check the assignments before retrying a failed request. GitHub can
    accept the change even if the response fails to convert.
    """
    _apply_at("https://api.github.com", owner, repo, number, name, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    name: String,
    creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    match \exhaustive\ _IssueLabelTarget(base_url, owner, repo, number)
    | let url: String =>
      _send(_IssueLabelTarget.expand(url + "{/name}", name), creds)
    | let e: req.InvalidURL => Promise[IssueLabelsOrError] .> apply(e)
    end

  fun _send(target: (String | req.InvalidURL), creds: req.Credentials)
    : Promise[IssueLabelsOrError]
  =>
    let p = Promise[IssueLabelsOrError]
    match \exhaustive\ target
    | let url: String =>
      let r = req.ResultReceiver[Array[Label] val](p, _IssueLabelsJSON)
      req.JSONRequester.delete(creds, url, r)
    | let e: req.InvalidURL => p(e)
    end
    p
