use "json"
use "promises"
use req = "request"

type GeneratedReleaseNotesOrError is (GeneratedReleaseNotes | req.RequestError)
  """
  The result of asking GitHub to generate release notes.
  """

class val GeneratedReleaseNotes
  """
  A proposed release name and Markdown body. Review both before you
  pass them to `CreateRelease`.
  """
  let name: String
  let body: String

  new val create(name': String, body': String) =>
    """
    Create a preview from the proposed name and body.
    """
    name = name'
    body = body'

primitive GeneratedReleaseNotesJSONConverter
  is req.JSONConverter[GeneratedReleaseNotes]
  """
  Convert a release notes preview.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GeneratedReleaseNotes ? =>
    """
    Require strings for `name` and `body`. The body can be empty.
    """
    GeneratedReleaseNotes(json("name").as_string()?, json("body").as_string()?)

primitive GenerateReleaseNotes
  """
  Ask GitHub for a release name and Markdown body. GitHub does not
  save the notes or create a release or tag. A fine-grained token
  needs write access to Contents.
  """
  fun apply(
    owner: String,
    repo: String,
    tag_name: String,
    creds: req.Credentials,
    target_commitish: (String | None) = None,
    previous_tag_name: (String | None) = None,
    configuration_file_path: (String | None) = None)
    : Promise[GeneratedReleaseNotesOrError]
  =>
    """
    For a new tag, supply a branch or commit SHA in `target_commitish`.
    GitHub ignores it for an existing tag. Set `previous_tag_name` to
    choose the start of the range. Use `configuration_file_path` to
    select a configuration file in the repository.

    A branch can advance after the preview. To use the same commit for
    a new tag, pass the same SHA here and to `CreateRelease`.

    `None` omits a field. An empty string sends an empty string.
    GitHub validates the body. An empty string, `.` or `..` for `owner`
    or `repo` gives `InvalidURL`. A 404 gives `UnexpectedStatus`.
    """
    _apply_at(
      "https://api.github.com",
      owner,
      repo,
      tag_name,
      creds,
      target_commitish,
      previous_tag_name,
      configuration_file_path)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    tag_name: String,
    creds: req.Credentials,
    target_commitish: (String | None) = None,
    previous_tag_name: (String | None) = None,
    configuration_file_path: (String | None) = None)
    : Promise[GeneratedReleaseNotesOrError]
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      _generate(
        url + "/releases",
        tag_name,
        creds,
        target_commitish,
        previous_tag_name,
        configuration_file_path)
    | let e: req.InvalidURL =>
      Promise[GeneratedReleaseNotesOrError] .> apply(e)
    end

  fun _generate(
    releases: String,
    tag_name: String,
    creds: req.Credentials,
    target_commitish: (String | None),
    previous_tag_name: (String | None),
    configuration_file_path: (String | None))
    : Promise[GeneratedReleaseNotesOrError]
  =>
    let p = Promise[GeneratedReleaseNotesOrError]
    match \exhaustive\ _RepositoryURL.from_repository(releases)
    | let url: String =>
      var obj = JSONObject.update("tag_name", tag_name)
      match target_commitish
      | let target: String => obj = obj.update("target_commitish", target)
      end
      match previous_tag_name
      | let previous: String => obj = obj.update("previous_tag_name", previous)
      end
      match configuration_file_path
      | let path: String => obj = obj.update("configuration_file_path", path)
      end
      let receiver =
        req.ResultReceiver[GeneratedReleaseNotes](
          p, GeneratedReleaseNotesJSONConverter)
      req.JSONRequester.post_ok(
        creds, url + "/generate-notes", obj.print(), receiver)
    | let e: req.InvalidURL => p(e)
    end
    p
