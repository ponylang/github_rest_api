use "json"
use "promises"
use req = "request"

type RepositoryLicenseOrError is (RepositoryLicense | req.RequestError)
  """
  A repository license file with its metadata, or a request error.
  """

class val RepositoryLicense
  """
  The license file and GitHub's classification at the requested Git ref.
  Check `file.encoding` before decoding `file.content`. The file preserves
  line breaks in the encoded content.
  """
  let file: RepositoryFile
  let license: License

  new val create(file': RepositoryFile, license': License) =>
    """
    Pair a license file with its metadata.
    """
    file = file'
    license = license'

primitive RepositoryLicenseJSONConverter is req.JSONConverter[RepositoryLicense]
  """
  Convert a repository license response without decoding the file.
  """
  fun apply(json: JSONNav, creds: req.Credentials): RepositoryLicense ? =>
    """
    Require a file and a nested `license` object. The license URL can be
    null, as it is for GitHub's `Other` classification.
    """
    RepositoryLicense(
      RepositoryFileJSONConverter(json, creds)?,
      LicenseJSONConverter(json("license"), creds)?)

primitive GetRepositoryLicense
  """
  Fetch the license file and its metadata. Public repositories need no
  token. A fine-grained token needs read access to Metadata.
  """
  fun apply(
    owner: String,
    repo: String,
    creds: req.Credentials,
    git_ref: (String | None) = None)
    : Promise[RepositoryLicenseOrError]
  =>
    """
    Omit `git_ref` for the default branch. Pass a branch, tag or commit
    SHA to select another revision. An empty `git_ref` gives `InvalidURL`.
    An empty string, `.` or `..` for `owner` or `repo` also gives `InvalidURL`.

    A 404 response gives `UnexpectedStatus` with the response body.
    A missing or null `license` object gives `ConversionFailed`.
    """
    _apply_at("https://api.github.com", owner, repo, creds, git_ref)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    creds: req.Credentials,
    git_ref: (String | None) = None)
    : Promise[RepositoryLicenseOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), creds, git_ref)

  fun _get(
    repository: (String | req.InvalidURL),
    creds: req.Credentials,
    git_ref: (String | None))
    : Promise[RepositoryLicenseOrError]
  =>
    let p = Promise[RepositoryLicenseOrError]
    match \exhaustive\ repository
    | let base: String =>
      let query =
        match \exhaustive\ git_ref
        | None => ""
        | "" =>
          p(req.InvalidURL("Git reference cannot be empty"))
          return p
        | let name: String => req.QueryParams([("ref", name)])
        end
      let receiver =
        req.ResultReceiver[RepositoryLicense](p, RepositoryLicenseJSONConverter)
      req.JSONRequester.get(creds, base + "/license" + query, receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
