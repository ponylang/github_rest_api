## Make RequestError a union of failure kinds

`RequestError` is now a union with one type for each kind of failure, so you can choose what to do by matching on the kind instead of comparing `message` strings. Before, telling a connection timeout from a TLS handshake failure meant matching `message` against `"Connection timed out"`, and a change to that wording silently changed the result.

The kinds are `ConnectionFailed`, `InvalidURL`, `RequestNotSent`, `ConnectionClosedEarly`, `InvalidHTTPResponse`, `UnexpectedStatus`, `RedirectRefused`, `InvalidJSON`, and `ConversionFailed`. Each kind has only the data that exists for it: `UnexpectedStatus` has `status` and `response_body`, `RedirectRefused` has `status`, and `ConnectionFailed` has the `net` package's `ConnectionFailureReason` in `reason`. Every kind has `message()`, so code that only reports a failure can call `message()` on a `RequestError` without matching. The documentation of each kind says whether retrying is safe.

Reading the status and body now needs a match on `UnexpectedStatus`:

Before:

```pony
| let e: RequestError =>
  if e.status == 404 then not_found() else env.out.print(e.message) end
```

After:

```pony
| let e: UnexpectedStatus if e.status == 404 => not_found()
| let e: RequestError => env.out.print(e.message())
```

Matching a connection timeout:

Before:

```pony
| let e: RequestError =>
  if e.message == "Connection timed out" then retry() end
```

After:

```pony
use "net"

| let e: ConnectionFailed if e.reason is ConnectionFailedTimeout => retry()
```

`UnexpectedStatus.message()` names the status, for example `Unexpected HTTP status 404`, where `message` used to be empty. The response body is still not part of the message.

Code that builds a `RequestError`, such as a test fake for an operation, uses the kind's constructor:

Before:

```pony
let err = RequestError(404, body)
```

After:

```pony
let err = UnexpectedStatus(404, body)
```

The receiver interfaces that the request actors report to (`JSONRequesterResultReceiver`, `LinkedResultReceiver`, `DeleteResultReceiver`, and `CheckResultReceiver`) now receive a `RequestError` in `failure`:

Before:

```pony
be failure(status: U16, response_body: String, message: String) =>
  ...
```

After:

```pony
be failure(err: RequestError) =>
  ...
```

Code that calls `failure` on one of the library's own receivers, such as `ResultReceiver` or `PaginatedResultReceiver`, now passes a `RequestError` too, for example `receiver.failure(UnexpectedStatus(404, body))`.
