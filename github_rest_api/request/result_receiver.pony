use "json"
use "promises"

actor ResultReceiver[A: Any val]
  """
  Generic receiver that converts a JSON response into a model type via a
  JSONConverter and fulfills the associated Promise with the result or a
  RequestError.
  """
  let _p: Promise[(A | RequestError)]
  let _converter: JSONConverter[A]

  new create(p: Promise[(A | RequestError)], c: JSONConverter[A]) =>
    _p = p
    _converter = c

  be success(json: JSONNav, creds: Credentials) =>
    """
    Converts `json` with `creds`, the credentials the requester sent the
    request with, and fulfills the Promise with the result, or with
    `ConversionFailed` if the converter raises.
    """
    try
      _p(_converter(json, creds)?)
    else
      _p(ConversionFailed)
    end

  be failure(err: RequestError) =>
    _p(err)
