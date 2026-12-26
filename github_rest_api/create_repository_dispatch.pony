use "json"
use "promises"
use req = "request"

primitive CreateRepositoryDispatch
  """
  Sends a `repository_dispatch` event to a repository. The event can
  trigger multiple workflows and webhooks. Use a fine-grained token with
  Contents write access or a classic personal access token with the
  `repo` scope.

  `Deleted` means GitHub accepted the event with a 204 response. GitHub
  returns no run ID. A workflow must listen for the event on the default
  branch to run. Check for delivery before retrying a failed request.
  GitHub can receive the event even if you receive no response.
  """
  fun apply(
    owner: String,
    repo: String,
    event_type: String,
    creds: req.Credentials,
    client_payload: (Array[(String, JSONValue)] val | None) = None)
    : Promise[req.DeletedOrError]
  =>
    """
    Use an event name of 1 to 100 characters. GitHub allows up to 10
    top-level properties in `client_payload` and requires the JSON
    payload to be smaller than 64 KB. GitHub validates these limits.
    Keep secrets out of the payload.

    `None` omits `client_payload`. An empty array sends an empty object.
    The last value for a repeated key wins. Use finite numbers. The JSON
    printer encodes non-finite floats as null.

    An empty string, `.` or `..` for `owner` or `repo` causes `InvalidURL`.
    """
    _apply_at(
      "https://api.github.com", owner, repo, event_type, creds, client_payload)

  fun _apply_at(
    base_url: String,
    owner: String,
    repo: String,
    event_type: String,
    creds: req.Credentials,
    client_payload: (Array[(String, JSONValue)] val | None) = None)
    : Promise[req.DeletedOrError]
  =>
    _dispatch(
      _RepositoryURL(base_url, owner, repo),
      event_type,
      creds,
      client_payload)

  fun _dispatch(
    repository_url: (String | req.InvalidURL),
    event_type: String,
    creds: req.Credentials,
    client_payload: (Array[(String, JSONValue)] val | None))
    : Promise[req.DeletedOrError]
  =>
    let p = Promise[req.DeletedOrError]
    match \exhaustive\ repository_url
    | let url: String =>
      var obj = JSONObject.update("event_type", event_type)
      match client_payload
      | let pairs: Array[(String, JSONValue)] val =>
        var data = JSONObject
        for (key, value) in pairs.values() do
          data = data.update(key, value)
        end
        obj = obj.update("client_payload", data)
      end
      req.NoContentRequester.post(
        creds,
        url + "/dispatches",
        obj.print(),
        req.DeletedResultReceiver(p))
    | let e: req.InvalidURL => p(e)
    end
    p
