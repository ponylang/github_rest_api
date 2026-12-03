## Reject request URLs that are not https or that contain userinfo

Previously, the request actors ignored the URL scheme and always connected with TLS, so `http://`, `ftp://` and scheme-less `//host/...` URLs all opened a TLS connection. They also connected to URLs that contain userinfo. For `https://api.github.com@evil.example/x`, the actor connected to `evil.example` and sent it your bearer token.

Now, every request actor accepts only absolute `https` URLs without userinfo. The scheme can be in any case, so `HTTPS://api.github.com/...` still works. For any other URL, the actor does not connect and reports status `0` with the message `Unable to parse URL`. High-level API operations fail with a `RequestError` that carries that status and message. The same rule applies to the URL that you pass to any `by_url` operation.

The message for an invalid request URL also no longer includes the URL. Earlier releases reported `Unable to parse URL: <url>`, which could repeat a password or token from the URL. Every invalid request URL, including one with whitespace, control characters, or an empty host, now reports only `Unable to parse URL`. If your code matches on the old message, match on `Unable to parse URL` instead.

GitHub does not serve the API over plain HTTP, and every URL that the library builds or receives from GitHub uses `https`. If your code passes an `http://api.github.com/...` URL to a request actor, change it to `https`.

Before:

```pony
req.JSONRequester.get(creds, "http://api.github.com/repos/ponylang/ponyc", receiver)
```

After:

```pony
req.JSONRequester.get(creds, "https://api.github.com/repos/ponylang/ponyc", receiver)
```
