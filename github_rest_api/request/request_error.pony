class val RequestError
  """
  A failed GitHub API request. Every operation fulfills its promise with
  either its result or a `RequestError`.

  `status` is the HTTP status of the response. It is `0` when the failure is
  not about the response status: the URL could not be built or parsed; the
  request could not be sent; the connection failed, timed out, or closed
  before the response was complete; the response was not valid HTTP; or a
  response with the expected status had JSON that could not be converted to
  the expected model.

  `response_body` is the body of a response with an unexpected status. It is
  empty for every other failure.

  `message` describes the failure for a person to read. It never includes the
  response body. It is empty for an unexpected status; `status` and
  `response_body` describe that failure instead. A non-zero `status` with a
  non-empty `message` means the library refused to follow a redirect, or a
  response with the expected status had a body that was not valid JSON.
  """
  let status: U16
  let response_body: String
  let message: String

  new val create(status': U16 = 0,
    response_body': String = "",
    message': String = "")
  =>
    status = status'
    response_body = response_body'
    message = message'
