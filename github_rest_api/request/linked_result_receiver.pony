use "json"

interface tag LinkedResultReceiver
  """
  Receives the result of an HTTP GET request that returns JSON along with a
  `Link` header.
  The requester calls exactly one of `success` and `failure`, one time.
  """
  be success(json: JSONNav, link_header: String, creds: Credentials)
    """
    Called with the parsed JSON body and the `Link` header when the request
    succeeds. `creds` are the credentials the requester sent the request with.
    They hold its token, so don't log them or give them to code that shouldn't
    act as that account.
    """

  be failure(err: RequestError)
    """
    Called when the request fails.
    """
