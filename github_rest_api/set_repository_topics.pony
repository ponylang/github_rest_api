use "json"
use "promises"
use req = "request"

type RepositoryTopicsOrError is (Array[String] val | req.RequestError)
  """
  The topic names GitHub returns after replacement, or a request error.
  Check the current topics before retrying a failed request. GitHub can
  accept the change even if the client cannot read the response.
  """

primitive SetRepositoryTopics
  """
  Replace all topics on a repository. A fine-grained token needs write
  access to Administration.
  """
  fun apply(
    owner: String,
    repo: String,
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[RepositoryTopicsOrError]
  =>
    """
    GitHub removes every topic you omit. An empty array clears all topics.
    To keep existing topics, collect their names from every page of
    `GetRepositoryTopics` before you build the replacement list.
    GitHub validates the names and saves them in lowercase. The result
    preserves the order of the names in the response.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    A 404 or 422 response gives `UnexpectedStatus`. A missing `names`
    array or a non-string entry gives `ConversionFailed`. Check the
    topics before you retry.
    """
    _apply_at("https://api.github.com", owner, repo, names, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[RepositoryTopicsOrError]
  =>
    _send(_RepositoryURL(base_url, owner, repo), names, creds)

  fun _send(
    target: (String | req.InvalidURL),
    names: Array[String] val,
    creds: req.Credentials)
    : Promise[RepositoryTopicsOrError]
  =>
    let p = Promise[RepositoryTopicsOrError]
    match \exhaustive\ target
    | let url: String =>
      let r = req.ResultReceiver[Array[String] val](p, _RepositoryTopicsJSON)
      let body: String =
        JSONObject.update("names", _StringArrayJSON(names)).print()
      req.JSONRequester.put(creds, url + "/topics", body, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive _RepositoryTopicsJSON is req.JSONConverter[Array[String] val]
  fun apply(json: JSONNav, creds: req.Credentials): Array[String] val ? =>
    let names = recover trn Array[String] end
    for item in json("names").as_array()?.values() do
      names.push(JSONNav(item).as_string()?)
    end
    consume names
