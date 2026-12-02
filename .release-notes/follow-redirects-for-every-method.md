## Follow same-origin redirects for every method

Before this change, the library followed only 301 and 307 redirects and only on GET requests. Write operations such as `CreateLabel`, `CreateRelease`, `CreateIssueComment`, and `DeleteLabel` failed when GitHub returned a 307 or 308 redirect (for example, after a repository rename), and GET requests failed on 302 and 308 redirects.

Now JSON GET requests, paginated list requests, and search requests follow up to 5 same-origin 301, 302, 307, or 308 redirects (the gist star check does not follow redirects). POST, PATCH, PUT, and DELETE requests follow up to 5 same-origin 307 or 308 redirects, resending the same method and request body. On POST, PATCH, PUT, and DELETE requests, the library does not follow 301, 302, or 303 redirects. For every redirect it handles, the library resolves relative `Location` headers against the request URL, refuses cross-origin targets, and stops after 5 hops.
