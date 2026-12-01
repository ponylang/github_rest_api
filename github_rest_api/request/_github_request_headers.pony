use http_client = "http_client"

primitive _GitHubRequestHeaders
  """
  Builds the headers that every GitHub REST API request needs, with a bearer
  `Authorization` header when `creds.token` is set. Callers add headers that
  depend on the request, such as `Content-Length`.

  `X-GitHub-Api-Version` names the API version that the models' JSON
  converters are written for. Change it only together with those converters.
  """
  fun apply(creds: Credentials): http_client.Headers iso^ =>
    recover iso
      let hdrs = http_client.Headers
      hdrs.set("User-Agent", "Pony GitHub Rest API Client")
      hdrs.set("Accept", "application/vnd.github.v3+json")
      hdrs.set("X-GitHub-Api-Version", "2022-11-28")
      match creds.token
      | let t: String =>
        (let n, let v) = http_client.BearerAuth(t)
        hdrs.set(n, v)
      end
      hdrs
    end
