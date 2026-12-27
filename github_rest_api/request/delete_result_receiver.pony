interface tag DeleteResultReceiver
  """
  Receive the result of a request that needs only a success status.
  Examples include deleting a label, starring a gist, sending a repository
  dispatch event and requesting a workflow rerun.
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
