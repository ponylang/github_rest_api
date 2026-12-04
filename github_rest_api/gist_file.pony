use "json"
use req = "request"

class val GistFile
  """
  A single file within a gist. Contains the file's metadata and optionally its
  content. The `content`, `encoding`, and `truncated` fields are only present
  when fetching a single gist; list endpoints omit them. Each is `None` when
  the response omits the field or its value is null.

  The `content_type` field corresponds to the `"type"` key in the GitHub JSON
  response (renamed because `type` is a Pony keyword).
  """
  let filename: String
  let content_type: String
  let language: (String | None)
  let raw_url: String
  let size: I64
  let content: (String | None)
  let encoding: (String | None)
  let truncated: (Bool | None)

  new val create(filename': String,
    content_type': String,
    language': (String | None),
    raw_url': String,
    size': I64,
    content': (String | None) = None,
    encoding': (String | None) = None,
    truncated': (Bool | None) = None)
  =>
    filename = filename'
    content_type = content_type'
    language = language'
    raw_url = raw_url'
    size = size'
    content = content'
    encoding = encoding'
    truncated = truncated'

primitive GistFileJSONConverter is req.JSONConverter[GistFile]
  """
  Converts a JSON object representing a single gist file into a GistFile.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GistFile ? =>
    """
    Converts a JSON object into a GistFile.
    """
    let filename = json("filename").as_string()?
    let content_type = json("type").as_string()?
    let language = JSONNavUtil.string_or_none(json("language"))?
    let raw_url = json("raw_url").as_string()?
    let size = json("size").as_i64()?
    let content_json = json("content")
    let content =
      if _JSONAbsentOrNull(content_json) then
        None
      else
        content_json.as_string()?
      end
    let encoding_json = json("encoding")
    let encoding =
      if _JSONAbsentOrNull(encoding_json) then
        None
      else
        encoding_json.as_string()?
      end
    let truncated_json = json("truncated")
    let truncated =
      if _JSONAbsentOrNull(truncated_json) then
        None
      else
        truncated_json.as_bool()?
      end

    GistFile(
      filename,
      content_type,
      language,
      raw_url,
      size,
      content,
      encoding,
      truncated)
