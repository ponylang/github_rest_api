## Reject ASCII whitespace and control characters in request URLs

Previously, request actors accepted URLs containing ASCII whitespace or control characters (bytes `0x00` through `0x20` and `0x7F`, such as spaces, tabs, carriage returns, or line feeds) and wrote those bytes into the HTTP/1.1 request line or `Host` header.

Now, every request actor rejects URLs that contain ASCII whitespace or control characters before opening a connection, reporting an `InvalidURL` error with the message `Unable to parse URL` to its receiver. High-level API operations fail with that error.
