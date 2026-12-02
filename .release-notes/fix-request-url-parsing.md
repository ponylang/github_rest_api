## Fix empty host, IPv6 literal, and empty path handling in request URLs

Before this change, for a URL with an empty host (such as `https:///repos/a/b`), a request actor opened a connection to loopback without TLS hostname verification. For an IPv6 literal URL (such as `https://[::1]:8443/repos/a/b`), a request actor passed the bracketed host to DNS and TLS, so the connection failed. For a URL with no path (such as `https://api.github.com`), a request actor sent a malformed HTTP/1.1 request line without a leading `/`.

Now every request actor rejects URLs with an empty host with `Unable to parse URL: <url>`. Every request actor strips brackets from IPv6 literal hosts before connecting. Every request actor normalizes an empty URL path to `/`.
