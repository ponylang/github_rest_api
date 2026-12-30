use "json"
use "promises"
use req = "request"

type RepositoryLanguagesOrError is (Array[(String, I64)] val | req.RequestError)
  """
  Each pair contains a language name and the number of bytes of code in
  that language. The pairs have no guaranteed order.
  """

primitive GetRepositoryLanguages
  """
  List the languages in a repository and the byte count for each language.
  Public repositories need no token. A fine-grained token needs read access
  to Metadata.
  """
  fun apply(owner: String, repo: String, creds: req.Credentials)
    : Promise[RepositoryLanguagesOrError]
  =>
    """
    An empty string, `.` or `..` for `owner` or `repo` gives `InvalidURL`.
    For a 200 response, malformed JSON gives `InvalidJSON`. The JSON must
    be an object whose values are nonnegative integers. Any other JSON
    value gives `ConversionFailed`. An empty object gives an empty array.
    A 404 response gives `UnexpectedStatus`.
    """
    _apply_at("https://api.github.com", owner, repo, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials)
    : Promise[RepositoryLanguagesOrError]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String => _get(url + "/languages", creds)
    | let e: req.InvalidURL => Promise[RepositoryLanguagesOrError] .> apply(e)
    end

  fun _get(url: String, creds: req.Credentials)
    : Promise[RepositoryLanguagesOrError]
  =>
    let p = Promise[RepositoryLanguagesOrError]
    let r =
      req.ResultReceiver[Array[(String, I64)] val](p, _RepositoryLanguagesJSON)
    req.JSONRequester.get(creds, url, r)
    p

primitive _RepositoryLanguagesJSON
  is req.JSONConverter[Array[(String, I64)] val]
  fun apply(json: JSONNav, creds: req.Credentials)
    : Array[(String, I64)] val ?
  =>
    let languages = recover trn Array[(String, I64)] end
    for (name, value) in json.as_object()?.pairs() do
      let bytes = JSONNav(value).as_i64()?
      if bytes < 0 then error end
      languages.push((name, bytes))
    end
    consume languages
