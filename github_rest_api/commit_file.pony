use "json"
use "promises"
use req = "request"

class val CommitFile
  """
  A file changed in a commit or across a comparison, with its SHA, status,
  and filename.
  """
  let _creds: req.Credentials
  let sha: String
  let status: String
  let filename: String

  new val create(creds: req.Credentials,
    sha': String,
    status': String,
    filename': String)
  =>
    _creds = creds
    sha = sha'
    status = status'
    filename = filename'

primitive CommitFileJSONConverter is req.JSONConverter[CommitFile]
  """
  Converts a JSON object into a CommitFile.
  """
  fun apply(json: JSONNav,
    creds: req.Credentials): CommitFile ?
  =>
    """
    Parses the JSON representation of a file in a commit or comparison.
    """
    let sha = json("sha").as_string()?
    let status = json("status").as_string()?
    let filename = json("filename").as_string()?

    CommitFile(creds, sha, status, filename)
