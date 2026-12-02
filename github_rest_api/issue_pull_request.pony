use "json"
use req = "request"

class val IssuePullRequest
  """
  Pull request metadata present on issues that are actually pull requests.

  When listing issues via the GitHub REST API, pull requests are included in
  the results. Each pull request has a `pull_request` sub-object containing
  URLs and optional merge timestamp. `merged_at` is `None` both when GitHub
  returns `null` (unmerged) and when GitHub omits the `merged_at` key from the
  response.
  """
  let url: String
  let html_url: String
  let diff_url: String
  let patch_url: String
  let merged_at: (String | None)

  new val create(
    url': String,
    html_url': String,
    diff_url': String,
    patch_url': String,
    merged_at': (String | None))
  =>
    url = url'
    html_url = html_url'
    diff_url = diff_url'
    patch_url = patch_url'
    merged_at = merged_at'

primitive IssuePullRequestJSONConverter is
  req.JSONConverter[IssuePullRequest]
  """
  Converts a JSON object into an IssuePullRequest.
  """
  fun apply(
    json: JSONNav,
    creds: req.Credentials): IssuePullRequest ?
  =>
    """
    Builds an IssuePullRequest from its JSON representation. Treats both a
    `null` value and an absent `merged_at` key as `None`, and raises an error
    if `merged_at` has any other JSON type.
    """
    let url = json("url").as_string()?
    let html_url = json("html_url").as_string()?
    let diff_url = json("diff_url").as_string()?
    let patch_url = json("patch_url").as_string()?
    let merged_at: (String | None) =
      match json("merged_at").json()
      | let s: String => s
      | None => None
      | JSONNotFound => None
      else
        error
      end

    IssuePullRequest(
      url, html_url, diff_url, patch_url, merged_at)
