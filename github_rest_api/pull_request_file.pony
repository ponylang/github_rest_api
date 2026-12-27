use "json"
use "promises"
use req = "request"
use ut = "uri/template"

class val PullRequestFile
  """
  A file changed in a pull request. The `status` field describes the
  change, such as `added`, `modified` or `removed`.
  """
  let _creds: req.Credentials
  let filename: String
  let status: String

  new val create(creds: req.Credentials, filename': String, status': String) =>
    _creds = creds
    filename = filename'
    status = status'

primitive GetPullRequestFiles
  """
  Fetches the files changed in a pull request as a paginated list. GitHub
  returns at most 3000 files for a pull request, even across pages.
  """
  fun apply(
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[(PaginatedList[PullRequestFile] | req.RequestError)]
  =>
    _apply_at("https://api.github.com", owner, repo, number, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    number: I64,
    creds: req.Credentials)
    : Promise[(PaginatedList[PullRequestFile] | req.RequestError)]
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
      Promise[(PaginatedList[PullRequestFile] | req.RequestError)] .> apply(
        req.InvalidURL(e.message))
    end

  fun by_url(
    url: String,
    creds: req.Credentials
  ): Promise[(PaginatedList[PullRequestFile] | req.RequestError)]
  =>
    """
    Fetches pull request files from a URL as a paginated list.
    """
    let plc =
      PaginatedListJSONConverter[PullRequestFile](PullRequestFileJSONConverter)
    let p = Promise[(PaginatedList[PullRequestFile] | req.RequestError)]
    let r = PaginatedResultReceiver[PullRequestFile](p, plc)

    req.LinkedJSONRequester(creds, url, r)
    p

primitive PullRequestFileJSONConverter is req.JSONConverter[PullRequestFile]
  """
  Converts a JSON object from the pull request files API into a
  PullRequestFile.
  """
  fun apply(json: JSONNav, creds: req.Credentials): PullRequestFile ? =>
    """
    Builds a PullRequestFile from its JSON representation.
    """
    PullRequestFile(
      creds, json("filename").as_string()?, json("status").as_string()?)
