use "json"
use "promises"
use req = "request"

type GitReferenceOrError is (GitReference | req.RequestError)
  """
  The result of fetching, creating or updating a Git reference.
  """

type GitReferencesOrError is (Array[GitReference] val | req.RequestError)
  """
  The result of listing Git references that share a prefix.
  """

class val GitReference
  """
  A Git reference and its immediate target. `reference` includes the
  `refs/` prefix, for example `refs/heads/main`. For an annotated tag,
  `object_sha` identifies the tag object. Use `Tag.commit_sha` if you
  need the commit instead. Check `object_type` before you use the SHA.
  GitHub can return object types other than `commit` and `tag`.
  """
  let reference: String
  let node_id: String
  let url: String
  let object_type: String
  let object_sha: String
  let object_url: String

  new val create(
    reference': String,
    node_id': String,
    url': String,
    object_type': String,
    object_sha': String,
    object_url': String)
  =>
    """
    Create a reference with the type, SHA and API URL of its target.
    """
    reference = reference'
    node_id = node_id'
    url = url'
    object_type = object_type'
    object_sha = object_sha'
    object_url = object_url'

primitive GitReferenceJSONConverter is req.JSONConverter[GitReference]
  """
  Convert a Git reference and the nested object that describes its target.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GitReference ? =>
    """
    Require the reference name, node ID, API URL and all three target fields.
    """
    let target = json("object")
    GitReference(
      json("ref").as_string()?,
      json("node_id").as_string()?,
      json("url").as_string()?,
      target("type").as_string()?,
      target("sha").as_string()?,
      target("url").as_string()?)

primitive _GitReferencesJSON is req.JSONConverter[Array[GitReference] val]
  fun apply(json: JSONNav, creds: req.Credentials): Array[GitReference] val ? =>
    let refs = recover trn Array[GitReference] end
    for item in json.as_array()?.values() do
      refs.push(GitReferenceJSONConverter(JSONNav(item), creds)?)
    end
    consume refs

primitive _GitReferenceURL
  fun apply(
    repository: (String | req.InvalidURL),
    operation: (GetGitReference | GetMatchingGitReferences),
    name: String)
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ repository
    | let base: String =>
      let template: String val =
        match \exhaustive\ operation
        | GetGitReference => base + "/git/ref{/ref}"
        | GetMatchingGitReferences =>
          if name == "" then return base + "/git/matching-refs/" end
          if (name == ".") or (name == "..") then
            return req.InvalidURL(
              "Git reference prefix cannot be \".\" or \"..\"")
          end
          base + "/git/matching-refs{/ref}"
        end
      _ExpandTemplateSegment(
        template, "ref", "Git reference", name, "Missing Git reference")
    | let e: req.InvalidURL => e
    end

primitive GetGitReference
  """
  Fetch one Git reference by name.
  """
  fun apply(
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials)
    : Promise[GitReferenceOrError]
  =>
    """
    Pass `heads/main` or `tags/0.16.0` without the leading `refs/`.
    A missing reference gives `UnexpectedStatus` with status 404.

    A fine-grained token needs read access to Contents. An empty owner
    or repository name or an empty reference causes `InvalidURL`.
    The same applies to `.` or `..` for `owner`, `repo` or `git_ref`.
    """
    _apply_at("https://api.github.com", owner, repo, git_ref, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    git_ref: String,
    creds: req.Credentials)
    : Promise[GitReferenceOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), git_ref, creds)

  fun _get(
    repository: (String | req.InvalidURL),
    git_ref: String,
    creds: req.Credentials)
    : Promise[GitReferenceOrError]
  =>
    let p = Promise[GitReferenceOrError]
    match \exhaustive\ _GitReferenceURL(repository, this, git_ref)
    | let url: String =>
      let r = req.ResultReceiver[GitReference](p, GitReferenceJSONConverter)
      req.JSONRequester.get(creds, url, r)
    | let e: req.InvalidURL => p(e)
    end
    p

primitive GetMatchingGitReferences
  """
  List references that start with `prefix`.
  """
  fun apply(
    owner: String,
    repo: String,
    prefix: String,
    creds: req.Credentials)
    : Promise[GitReferencesOrError]
  =>
    """
    Pass a prefix such as `heads/feature` without the leading `refs/`.
    GitHub returns an empty array if nothing matches. An empty prefix
    requests all references in one response. Use a narrow prefix to
    limit memory use.

    A fine-grained token needs read access to Contents. An empty owner
    or repository name causes `InvalidURL`.
    The same applies to `.` or `..` for `owner`, `repo` or `prefix`.
    """
    _apply_at("https://api.github.com", owner, repo, prefix, creds)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    prefix: String,
    creds: req.Credentials)
    : Promise[GitReferencesOrError]
  =>
    _get(_RepositoryURL(base_url, owner, repo), prefix, creds)

  fun _get(
    repository: (String | req.InvalidURL),
    prefix: String,
    creds: req.Credentials)
    : Promise[GitReferencesOrError]
  =>
    let p = Promise[GitReferencesOrError]
    match \exhaustive\ _GitReferenceURL(repository, this, prefix)
    | let url: String =>
      let r = req.ResultReceiver[Array[GitReference] val](p, _GitReferencesJSON)
      req.JSONRequester.get(creds, url, r)
    | let e: req.InvalidURL => p(e)
    end
    p
