## Give result receivers the credentials the request was sent with

`ResultReceiver`, `PaginatedResultReceiver`, and `SearchResultReceiver` took their own credentials, separate from the ones you gave the request actor. The receiver built the model with its own credentials, so passing different credentials in the two places gave you a model whose own requests, such as `issue.get_comments()`, used different credentials than the request that fetched it.

Now `JSONRequester` and `LinkedJSONRequester` pass the credentials they sent the request with to the receiver's `success`, and the three receivers no longer take credentials. A model, and a page with its `prev_page()` and `next_page()`, always gets the credentials of the request that fetched it. Code that only calls the library's operations, such as `GetIssue` or `SearchIssues`, needs no change.

Code that creates one of the three receivers must drop the credentials argument.

Before:

```pony
let receiver = ResultReceiver[Issue](creds, p, IssueJSONConverter)
JSONRequester.get(creds, url, receiver)
```

After:

```pony
let receiver = ResultReceiver[Issue](p, IssueJSONConverter)
JSONRequester.get(creds, url, receiver)
```

`PaginatedResultReceiver` and `SearchResultReceiver` change the same way.

Code that implements `JSONRequesterResultReceiver` or `LinkedResultReceiver` must add a `creds` parameter to `success`.

Before:

```pony
be success(json: JSONNav) =>
  ...

be success(json: JSONNav, link_header: String) =>
  ...
```

After:

```pony
be success(json: JSONNav, creds: Credentials) =>
  ...

be success(json: JSONNav, link_header: String, creds: Credentials) =>
  ...
```

Code that calls `success` on one of these receivers passes the credentials too, for example `receiver.success(json, creds)` or `receiver.success(json, link_header, creds)`.

To give a model credentials other than the ones its request was sent with, implement `JSONRequesterResultReceiver` or `LinkedResultReceiver` yourself and call the converter with those credentials.
