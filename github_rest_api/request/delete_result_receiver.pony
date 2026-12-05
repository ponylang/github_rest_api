interface tag DeleteResultReceiver
  """
  Receives the result of an HTTP request that expects no response body (204 No
  Content). Used for DELETE and PUT operations like deleting a label or starring
  a gist.
  The requester calls exactly one of `success` and `failure`, one time.
  """
  be success()
    """
    Called when the request succeeds.
    """

  be failure(err: RequestError)
    """
    Called with the failure when the request fails.
    """
