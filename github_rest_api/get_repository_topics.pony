use "json"
use "promises"
use req = "request"

primitive GetRepositoryTopics
  """
  List the topic names that describe a repository. Public repositories
  need no token. A fine-grained token needs read access to Metadata.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[String] | req.RequestError)]
  =>
    """
    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    Use `MakePerPage` to set the page size. The page preserves the order
    of GitHub's `names` array. An empty array gives an empty page. A
    missing array or a non-string entry gives `ConversionFailed`.
    A 404 response gives `UnexpectedStatus`.

    Use `next_page` and `prev_page` to fetch adjacent pages. These calls
    send any token to the link targets that GitHub supplies.
    """
    _apply_at("https://api.github.com", owner, repo, creds, per_page)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    per_page: (PerPage | None) = None)
    : Promise[(PaginatedList[String] | req.RequestError)]
  =>
    _get(_RepositoryURL(base_url, owner, repo), creds, per_page)

  fun _get(
    repository_url: (String | req.InvalidURL),
    creds: req.Credentials,
    per_page: (PerPage | None))
    : Promise[(PaginatedList[String] | req.RequestError)]
  =>
    match \exhaustive\ repository_url
    | let url: String =>
      let params = recover trn Array[(String, String)] end
      match per_page
      | let n: PerPage => params.push(("per_page", n().string()))
      end
      let target: String = url + "/topics" + req.QueryParams(consume params)
      _NamedArrayPage[String]("names", _TopicNameConverter).fetch(target, creds)
    | let e: req.InvalidURL =>
      Promise[(PaginatedList[String] | req.RequestError)] .> apply(e)
    end

primitive _TopicNameConverter is req.JSONConverter[String]
  fun apply(json: JSONNav, creds: req.Credentials): String ? =>
    json.as_string()?
