use "json"
use "promises"
use req = "request"
use ut = "uri/template"

type PullRequestFiles is Array[PullRequestFile] val

type PullRequestFilesOrError is
  (PullRequestFiles | req.RequestError)

class val PullRequestFile
  """
  A file changed in a pull request. Currently only captures the filename.
  """
  let _creds: req.Credentials
  let filename: String

  new val create(creds: req.Credentials, filename': String) =>
    _creds = creds
    filename = filename'

primitive GetPullRequestFiles
  """
  Fetches the list of files changed in a pull request.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials): Promise[PullRequestFilesOrError]
  =>
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials): Promise[PullRequestFilesOrError]
  =>
    match \exhaustive\ ut.URITemplateParse(
      base_url + "/repos" +
      "{/owner}{/repo}/pulls{/number}/files")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
        .> set("number", number.string())
      let u: String val = tpl.expand(vars)
      by_url(u, creds)
    | let e: ut.URITemplateParseError =>
      Promise[PullRequestFilesOrError] .> apply(
        req.RequestError(
          where message' = e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials
  ): Promise[PullRequestFilesOrError]
  =>
    """
    Fetches pull request files from a URL.
    """
    let p = Promise[PullRequestFilesOrError]
    let r =
      req.ResultReceiver[PullRequestFiles](
        creds,
        p,
        PullRequestFilesJSONConverter)

    req.JSONRequester.get(creds, url, r)
    p

primitive PullRequestFilesJSONConverter is
  req.JSONConverter[Array[PullRequestFile] val]
  """
  Converts a JSON array of pull request file objects into an Array of
  PullRequestFile.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials): Array[PullRequestFile] val ?
  =>
    """
    Builds a PullRequestFile array from JSON.
    """
    let files = recover trn Array[PullRequestFile] end

    for i in json.as_array()?.values() do
      let json_i = JSONNav(i)
      let filename = json_i("filename").as_string()?
      let file = PullRequestFile(creds, filename)
      files.push(file)
    end

    consume files
