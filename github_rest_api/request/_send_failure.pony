use http_client = "http_client"

primitive _SendFailure
  """
  Return the send error, or None if the client accepted the request.
  The client can accept a request for immediate or later transmission.
  If the connection closes before the response arrives, the server may
  already have acted on the request.
  """
  fun apply(result: http_client.SendRequestResult)
    : (http_client.SendRequestError | None)
  =>
    match result
    | let failure: http_client.SendRequestError => failure
    else
      None
    end
