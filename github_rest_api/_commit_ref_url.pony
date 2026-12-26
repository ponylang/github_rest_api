use req = "request"

primitive _CommitRefURL
  fun apply(base_url: String, owner: String, repo: String, git_ref: String)
    : (String | req.InvalidURL)
  =>
    match \exhaustive\ _RepositoryURL(base_url, owner, repo)
    | let url: String =>
      _ExpandTemplateSegment(
        url + "/commits{/ref}",
        "ref",
        "Git reference",
        git_ref,
        "Missing commit reference")
    | let e: req.InvalidURL => e
    end

  fun from_commit(url: String): (String | req.InvalidURL) =>
    if url.contains("?") or url.contains("#") then
      req.InvalidURL("Expected a commit URL without a query or fragment")
    else
      url
    end
