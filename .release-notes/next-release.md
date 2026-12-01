## Send the GitHub REST API version with every request

Every request now sends the header `X-GitHub-Api-Version: 2022-11-28`. That is the REST API version that the library's models are written for. GitHub already uses 2022-11-28 for requests that don't send the header, so no response changes today. When GitHub moves its default to a newer version, responses to this library keep the shape that its models parse.

## Move `LinkedJSONRequester` and `LinkedResultReceiver` to the `request` package

We moved `LinkedJSONRequester` and `LinkedResultReceiver` from the `github_rest_api` package to the `github_rest_api/request` package, next to the other request actors. A program that imports `github_rest_api/request` without an alias, as the README and the examples do, needs no change. A program that names either type through the `github_rest_api` package must name it through `github_rest_api/request` instead.

Before:

```pony
use gh = "github_rest_api"
use "json"

actor MyReceiver is gh.LinkedResultReceiver
  be success(json: JSONNav, link_header: String) => None
  be failure(status: U16, response_body: String, message: String) => None
```

After:

```pony
use req = "github_rest_api/request"
use "json"

actor MyReceiver is req.LinkedResultReceiver
  be success(json: JSONNav, link_header: String) => None
  be failure(status: U16, response_body: String, message: String) => None
```

The same change applies to calls: `gh.LinkedJSONRequester(creds, url, receiver)` becomes `req.LinkedJSONRequester(creds, url, receiver)`.
