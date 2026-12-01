## Refuse redirects to a different origin

Before this change, when a GET request, or a request for a page of a paginated list or of search results, got a 301 or 307 response, the library sent a new request to the URL in the `Location` header. The new request carried the same credentials, including your bearer token, to whatever host that URL named.

Now the library follows a 301 or 307 only when the `Location` is an absolute URL with the same origin as the request: the same scheme, host, and port. The library does not follow a redirect to a different origin, and it does not send your token there. Instead, the request fails. The operation's promise gets a `RequestError` with the status of the redirect and the message `Refused redirect to a different origin: ` followed by the other origin, for example `https://example.com:443`.

GitHub's own redirects for the operations in this library stay on `api.github.com`, so you should see no change in normal use.
