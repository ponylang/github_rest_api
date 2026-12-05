## Fail requests that do not complete within 60 seconds

A server that sent a little data at least once a minute could keep a request open, and its promise unfulfilled, for as long as it liked. Every read reset the 60-second idle timeout, and nothing else limited a request once its connection was ready.

Now every request must complete within 60 seconds of starting. The time spent on the DNS lookup, the connect, the TLS handshake, every redirect hop, and the response all counts toward the 60 seconds. When the 60 seconds run out, the request fails with the new `RequestTimedOut` kind of `RequestError`, whose message is `Request did not complete within 60 seconds`. The request may have been sent, and GitHub may have acted on it, so treat it like `ConnectionClosedEarly` when deciding whether to retry. The 60 seconds can't be changed, and they apply to a slow but healthy response too: a response that takes longer than 60 seconds to arrive now fails.

```pony
match result
| RequestTimedOut => env.out.print("GitHub took too long; try again later")
| let e: RequestError => env.out.print(e.message())
end
```
