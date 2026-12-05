interface tag CheckResultReceiver
  """
  Receives the result of an HTTP status check where 204 means true and 404
  means false. Used for endpoints like "is this gist starred?" that indicate
  their answer via status code rather than a response body.
  The requester calls exactly one of `success` and `failure`, one time.
  """
  be success(value: Bool)
    """
    Called with true for a 204 response and false for a 404.
    """

  be failure(err: RequestError)
    """
    Called with the failure when the request fails.
    """
