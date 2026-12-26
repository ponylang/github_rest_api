use req = "request"
use ut = "uri/template"

primitive _ActionsRepositoryURL
  fun apply(base_url: String, owner: String, repo: String)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check("Owner", owner)
    | let e: req.InvalidURL => return e
    end
    match _ValidPathSegment.check("Repository", repo)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(base_url + "/repos{/owner}{/repo}")
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables
        .> set("owner", owner)
        .> set("repo", repo)
      from_repository(tpl.expand(vars))
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun from_repository(url: String): (String | req.InvalidURL) =>
    if url.contains("?") or url.contains("#") then
      req.InvalidURL("Expected a repository URL without a query or fragment")
    else
      url
    end
