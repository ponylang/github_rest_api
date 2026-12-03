## Time out connections that don't finish connecting within 30 seconds

Before this change, a request had no time limit while it connected. If a server accepted the TCP connection and then never completed the TLS handshake, the operation's promise was never fulfilled. If a host never answered the TCP connect at all, the request waited for the operating system to give up, which takes about two minutes on Linux, and then failed with `Unable to connect`.

Now each connection gets 30 seconds to finish the TCP connect and the TLS handshake. If it doesn't, the request fails, and the operation's promise gets a `RequestError` with status `0` and the message `Connection timed out`. Request actors report the same status and message to their receiver. The DNS lookup isn't part of the 30 seconds. Each redirect hop gets its own 30 seconds. Once the connection is ready, only the 60-second idle timeout applies, as before.
