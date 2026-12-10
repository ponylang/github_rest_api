use "json"

interface tag JSONRequesterResultReceiver
  """
  Receives the result of a JSON API request: either a parsed JSON response
  on success, or a `RequestError` on failure.
  The requester calls exactly one of `success` and `failure`, one time.
  """
  be success(json: JSONNav, creds: Credentials)
    """
    Called with the parsed JSON body when the request succeeds. `creds` are
    the credentials the requester sent the request with. They hold its token,
    so don't log them or give them to code that shouldn't act as that
    account.
    """

  be failure(err: RequestError)
    """
    Called with the failure when the request fails.
    """
