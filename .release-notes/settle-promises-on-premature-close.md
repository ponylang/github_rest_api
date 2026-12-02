## Report failures when HTTP connections close early or sending fails

Previously, request actors did not notify their receivers when a server closed the connection before completing a response, when an established connection reached the 60-second idle timeout, or when sending the HTTP request failed. High-level API operations left their `Promise` unsettled.

Now, every request actor reports a failure with status `0` to its receiver in each case. When a connection closes early, times out after the TLS handshake, or closes before the actor sends the request, the error message is `"Connection closed before response completed"`. High-level API operations fulfill their `Promise` with a `RequestError` that contains that status and message.
