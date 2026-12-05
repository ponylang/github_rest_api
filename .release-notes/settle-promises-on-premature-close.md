## Report failures when HTTP connections close early or sending fails

Previously, request actors did not notify their receivers when a server closed the connection before completing a response, when an established connection reached the 60-second idle timeout, or when sending the HTTP request failed. High-level API operations left their `Promise` unsettled.

Now, every request actor reports a failure to its receiver in each case. When a connection closes early after the actor sends the request, the error is `ConnectionClosedEarly`, whose message is `"Connection closed before response completed"`. When the connection closes before the actor sends the request, or sending fails, the error is `RequestNotSent`, whose message is `"Failed to send request"`. High-level API operations fulfill their `Promise` with that error. A request that runs out of time, including one whose connection sits idle, fails with `RequestTimedOut`; see "Fail requests that do not complete within 60 seconds".
