use "json"

interface tag LinkedResultReceiver
  """
  Receives the result of an HTTP GET request that returns JSON along with a
  `Link` header.
  The requester calls exactly one of `success` and `failure`, one time.
  """
  be success(json: JSONNav, link_header: String)
    """
    Called when the request succeeds with parsed JSON.
    """

  be failure(err: RequestError)
    """
    Called when the request fails.
    """
