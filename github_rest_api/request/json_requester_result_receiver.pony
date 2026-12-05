use "json"

interface tag JSONRequesterResultReceiver
  """
  Receives the result of a JSON API request: either a parsed JSON response
  on success, or a `RequestError` on failure.
  The requester calls exactly one of `success` and `failure`, one time.
  """
  be success(json: JSONNav)
    """
    Called with the parsed JSON body when the request succeeds.
    """

  be failure(err: RequestError)
    """
    Called with the failure when the request fails.
    """
