use "json"
use req = "request"

class val License
  """
  A repository license as returned by the GitHub REST API. Contains the
  license's SPDX identifier, display name, and key. `spdx_id` and `url` are
  `None` when their value is null. GitHub's "Other" license, for a license it
  can't identify, has a null `url`.
  """
  let _creds: req.Credentials
  let node_id: String
  let name: String
  let key: String
  let spdx_id: (String | None)
  let url: (String | None)

  new val create(creds: req.Credentials,
    node_id': String,
    name': String,
    key': String,
    spdx_id': (String | None),
    url': (String | None))
  =>
    _creds = creds
    node_id = node_id'
    name = name'
    key = key'
    spdx_id = spdx_id'
    url = url'

primitive LicenseJSONConverter is req.JSONConverter[License]
  """
  Converts a JSON object into a License.
  """
  fun apply(json: JSONNav, creds: req.Credentials): License ? =>
    """
    Parses the JSON representation of a license.
    """
    let node_id = json("node_id").as_string()?
    let name = json("name").as_string()?
    let key = json("key").as_string()?
    let spdx_id = JSONNavUtil.string_or_none(json("spdx_id"))?
    let url = JSONNavUtil.string_or_none(json("url"))?

    License(
      creds,
      node_id,
      name,
      key,
      spdx_id,
      url)
