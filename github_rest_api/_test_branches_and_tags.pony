use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _BranchTagTestFixture
  fun repo(base_url: String, creds: req.Credentials): Repository ? =>
    let json =
      _TestRepositoryJSON("x")
        .update("branches_url", base_url + "/mock/branches{/branch}")
        .update("tags_url", base_url + "/mock/tags")
    RepositoryJSONConverter(JSONNav(json), creds)?

  fun single_branch_json(base_url: String): String =>
    let commit =
      JSONObject
        .update("sha", "deadbeef1234")
        .update("url", base_url + "/mock/commits/deadbeef1234")
        .update("commit", _TestGitCommitJSON("main"))
    let protection = JSONObject.update("enabled", true)
    let links = JSONObject.update("self", base_url + "/repos/o/r/branches/main")
    JSONObject
      .update("name", "release/1.x")
      .update("commit", commit)
      .update("protected", true)
      .update("protection", protection)
      .update("_links", links)
      .print()

primitive \nodoc\ _BranchAndTagTests
  fun tests(test: PonyTest) =>
    test(_TestFollowsNextPage[Branch](
      "branches/list-pagination",
      "48463",
      JSONArray.push(_TestBranchJSON("first", true)).print(),
      JSONArray.push(_TestBranchJSON("second", false)).print(),
      "bname_first:bsha_first:burl_first:true",
      "bname_second:bsha_second:burl_second:false",
      {(b: Branch): String =>
        b.name + ":" + b.commit_sha + ":" + b.commit_url + ":" +
          b.protected.string()
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        GetRepositoryBranches._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestFollowsNextPage[Branch](
      "branches/oo-list-pagination",
      "48464",
      JSONArray.push(_TestBranchJSON("first", true)).print(),
      JSONArray.push(_TestBranchJSON("second", false)).print(),
      "bname_first:bsha_first:burl_first:true",
      "bname_second:bsha_second:burl_second:false",
      {(b: Branch): String =>
        b.name + ":" + b.commit_sha + ":" + b.commit_url + ":" +
          b.protected.string()
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        try
          _BranchTagTestFixture.repo(base_url, creds)?.get_branches()
        else
          Promise[(PaginatedList[Branch] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestGetBranch200AndGetCommit)
    test(_TestRepoGetBranch200)
    test(_TestGetBranch404)
    test(_TestGetBranch301Redirect)
    test(_TestGetBranchInvalidPathSegments)
    test(_TestGetRepositoryBranchesInvalidPathSegments)
    test(_TestBranchURLValidBoundaries)
    test(_TestInvalidWriteTemplate[PaginatedList[Branch]](
      "branches/invalid-template/get-repository-branches",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        GetRepositoryBranches._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[Branch](
      "branches/invalid-template/get-branch",
      {(creds: req.Credentials): Promise[BranchOrError] =>
        GetBranch._apply_at("https://invalid{", "o", "r", "main", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Branch]](
      "branches/invalid-template/repo-get-branches",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        try
          _BranchTagTestFixture.repo("https://invalid{", creds)?.get_branches()
        else
          Promise[(PaginatedList[Branch] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[Branch](
      "branches/invalid-template/repo-get-branch",
      {(creds: req.Credentials): Promise[BranchOrError] =>
        try
          _BranchTagTestFixture.repo("https://invalid{", creds)?
            .get_branch("main")
        else
          Promise[BranchOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidBranchTemplateError(
      "branches/invalid-template/repo-get-branch-plain-url",
      "https://example.invalid/mock/branches"))
    test(_TestInvalidBranchTemplateError(
      "branches/invalid-template/repo-get-branch-wrong-var",
      "https://example.invalid/mock/branches{/other}"))
    test(_TestInvalidBranchTemplateError(
      "branches/invalid-template/repo-get-branch-fragment-var",
      "https://example.invalid/mock/branches{#branch}"))
    test(_TestFollowsNextPage[Tag](
      "tags/list-pagination",
      "48469",
      JSONArray.push(_TestTagJSON("first")).print(),
      JSONArray.push(_TestTagJSON("second")).print(),
      "tname_first:tsha_first:turl_first:tzip_first:ttar_first",
      "tname_second:tsha_second:turl_second:tzip_second:ttar_second",
      {(t: Tag): String =>
        t.name + ":" + t.commit_sha + ":" + t.commit_url + ":" +
          t.zipball_url + ":" + t.tarball_url
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Tag] | req.RequestError)]
      =>
        GetRepositoryTags._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestFollowsNextPage[Tag](
      "tags/oo-list-pagination",
      "48470",
      JSONArray.push(_TestTagJSON("first")).print(),
      JSONArray.push(_TestTagJSON("second")).print(),
      "tname_first:tsha_first:turl_first:tzip_first:ttar_first",
      "tname_second:tsha_second:turl_second:tzip_second:ttar_second",
      {(t: Tag): String =>
        t.name + ":" + t.commit_sha + ":" + t.commit_url + ":" +
          t.zipball_url + ":" + t.tarball_url
      } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Tag] | req.RequestError)]
      =>
        try
          _BranchTagTestFixture.repo(base_url, creds)?.get_tags()
        else
          Promise[(PaginatedList[Tag] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestGetRepositoryTagsInvalidPathSegments)
    test(_TestTagURLValidBoundaries)
    test(_TestGetTagsAndGetCommit)
    test(_TestInvalidWriteTemplate[PaginatedList[Tag]](
      "tags/invalid-template/get-repository-tags",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Tag] | req.RequestError)]
      =>
        GetRepositoryTags._apply_at("https://invalid{", "o", "r", creds)
      } val))

class \nodoc\ _TestGetBranch200AndGetCommit is UnitTest
  fun name(): String => "branches/get-branch-200-and-get-commit"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48465"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_branch")?, sslctx)
    let branch_body = _BranchTagTestFixture.single_branch_json(base_url)
    let commit_body: String =
      _TestCommitJSON("tip").update("sha", "deadbeef1234").print()
    let responder: _Responder =
      {(request: String)(branch_body, commit_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_branch\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at(
          "GET /repos/o/r/branches/release%2F1.x HTTP/1.1\r\n")
        then
          "HTTP/1.1 200 OK\r\nContent-Length: " + branch_body.size().string() +
            "\r\n\r\n" + branch_body
        elseif request.at("GET /mock/commits/deadbeef1234 HTTP/1.1\r\n") then
          "HTTP/1.1 200 OK\r\nContent-Length: " + commit_body.size().string() +
            "\r\n\r\n" + commit_body
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          GetBranch._apply_at(base_url, "o", "r", "release/1.x", creds)
            .next[None](
              _BranchAssertions~after_branch_fetch_commit(h, base_url))
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestRepoGetBranch200 is UnitTest
  fun name(): String => "branches/oo-get-branch-200"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48466"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_branch")?, sslctx)
    let repo = _BranchTagTestFixture.repo(base_url, creds)?
    let branch_body = _BranchTagTestFixture.single_branch_json(base_url)
    let responder: _Responder =
      {(request: String)(branch_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_branch\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /mock/branches/release%2F1.x HTTP/1.1\r\n") then
          "HTTP/1.1 200 OK\r\nContent-Length: " + branch_body.size().string() +
            "\r\n\r\n" + branch_body
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, repo) =>
          repo.get_branch("release/1.x")
            .next[None](_BranchAssertions~expect_single_branch(h, base_url))
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestGetBranch404 is UnitTest
  fun name(): String => "branches/get-branch-404"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48467"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let responder: _Responder =
      {(request: String): String =>
        if request.at("GET /repos/o/r/branches/missing HTTP/1.1\r\n") then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          GetBranch._apply_at(base_url, "o", "r", "missing", creds)
            .next[None](_BranchAssertions~expect_unexpected_status(h, 404))
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestGetBranch301Redirect is UnitTest
  fun name(): String => "branches/get-branch-301-redirect"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48468"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let branch_body = _BranchTagTestFixture.single_branch_json(base_url)
    let responder: _Responder =
      {(request: String)(base_url, branch_body): String =>
        if request.at("GET /repos/o/r/branches/old HTTP/1.1\r\n") then
          "HTTP/1.1 301 Moved Permanently\r\nLocation: " + base_url +
            "/repos/o/r/branches/release%2F1.x\r\nContent-Length: 0\r\n\r\n"
        elseif request.at(
          "GET /repos/o/r/branches/release%2F1.x HTTP/1.1\r\n")
        then
          "HTTP/1.1 200 OK\r\nContent-Length: " + branch_body.size().string() +
            "\r\n\r\n" + branch_body
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          GetBranch._apply_at(base_url, "o", "r", "old", creds)
            .next[None](_BranchAssertions~expect_single_branch(h, base_url))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _BranchAssertions
  fun after_branch_fetch_commit(
    h: TestHelper,
    base_url: String,
    result: BranchOrError)
  =>
    match \exhaustive\ result
    | let branch: Branch =>
      h.assert_eq[String]("release/1.x", branch.name)
      h.assert_eq[String]("deadbeef1234", branch.commit_sha)
      h.assert_eq[String](
        base_url + "/mock/commits/deadbeef1234", branch.commit_url)
      h.assert_true(branch.protected)
      branch.get_commit().next[None](this~_expect_commit(h))
    | let e: req.RequestError =>
      h.fail("Expected Branch, got: " + e.message())
      h.complete(false)
    end

  fun _expect_commit(h: TestHelper, result: CommitOrError) =>
    match \exhaustive\ result
    | let commit: Commit =>
      h.assert_eq[String]("deadbeef1234", commit.sha)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Commit from Branch.get_commit, got: " + e.message())
      h.complete(false)
    end

  fun expect_single_branch(
    h: TestHelper,
    base_url: String,
    result: BranchOrError)
  =>
    match \exhaustive\ result
    | let branch: Branch =>
      h.assert_eq[String]("release/1.x", branch.name)
      h.assert_eq[String]("deadbeef1234", branch.commit_sha)
      h.assert_eq[String](
        base_url + "/mock/commits/deadbeef1234", branch.commit_url)
      h.assert_true(branch.protected)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Branch, got: " + e.message())
      h.complete(false)
    end

  fun expect_unexpected_status(
    h: TestHelper,
    expected: U16,
    result: BranchOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](expected, s.status())
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus, got: " + e.message())
      h.complete(false)
    | let _: Branch =>
      h.fail("Expected UnexpectedStatus, got Branch")
      h.complete(false)
    end

class \nodoc\ _TestGetBranchInvalidPathSegments is UnitTest
  fun name(): String => "branches/invalid-path-segments/get-branch"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let repo = _BranchTagTestFixture.repo("https://example.invalid", creds)?
    let cases: Array[(String, String, String, Bool, String)] val =
      [ ("", "r", "main", false, "Owner cannot be empty, \".\", or \"..\"")
        (".", "r", "main", false, "Owner cannot be empty, \".\", or \"..\"")
        ("..", "r", "main", false, "Owner cannot be empty, \".\", or \"..\"")
        ("o", "", "main", false, "Repository cannot be empty, \".\", or \"..\"")
        ("o", ".", "main", false,
          "Repository cannot be empty, \".\", or \"..\"")
        ("o", "..", "main", false,
          "Repository cannot be empty, \".\", or \"..\"")
        ("o", "r", "", false, "Branch cannot be empty, \".\", or \"..\"")
        ("o", "r", ".", false, "Branch cannot be empty, \".\", or \"..\"")
        ("o", "r", "..", false, "Branch cannot be empty, \".\", or \"..\"")
        ("o", "r", "", true, "Branch cannot be empty, \".\", or \"..\"")
        ("o", "r", ".", true, "Branch cannot be empty, \".\", or \"..\"")
        ("o", "r", "..", true, "Branch cannot be empty, \".\", or \"..\"") ]
    h.long_test(2_000_000_000)
    _GetBranchInvalidChain.run(h, creds, repo, cases, 0)

primitive \nodoc\ _GetBranchInvalidChain
  fun run(
    h: TestHelper,
    creds: req.Credentials,
    repo: Repository,
    cases: Array[(String, String, String, Bool, String)] val,
    idx: USize)
  =>
    try
      (let owner, let rname, let branch, let use_oo, let expected) = cases(idx)?
      let p =
        if use_oo then
          repo.get_branch(branch)
        else
          GetBranch._apply_at(
            "https://example.invalid", owner, rname, branch, creds)
        end
      p.next[None](this~_after(h, creds, repo, cases, idx, expected))
    else
      h.complete(true)
    end

  fun _after(
    h: TestHelper,
    creds: req.Credentials,
    repo: Repository,
    cases: Array[(String, String, String, Bool, String)] val,
    idx: USize,
    expected: String,
    result: BranchOrError)
  =>
    match \exhaustive\ result
    | let e: req.InvalidURL =>
      h.assert_eq[String](expected, e.message())
      run(h, creds, repo, cases, idx + 1)
    | let e: req.RequestError =>
      h.fail("Expected InvalidURL, got: " + e.message())
      h.complete(false)
    | let _: Branch =>
      h.fail("Expected InvalidURL, got Branch")
      h.complete(false)
    end

class \nodoc\ _TestGetRepositoryBranchesInvalidPathSegments is UnitTest
  fun name(): String => "branches/invalid-path-segments/get-repository-branches"

  fun ref apply(h: TestHelper) =>
    let cases: Array[(String, String, String)] val =
      [ ("", "r", "Owner cannot be empty, \".\", or \"..\"")
        (".", "r", "Owner cannot be empty, \".\", or \"..\"")
        ("..", "r", "Owner cannot be empty, \".\", or \"..\"")
        ("o", "", "Repository cannot be empty, \".\", or \"..\"")
        ("o", ".", "Repository cannot be empty, \".\", or \"..\"")
        ("o", "..", "Repository cannot be empty, \".\", or \"..\"") ]
    h.long_test(2_000_000_000)
    _ListBranchesInvalidChain.run(h, _TestDummyCredentials(h), cases, 0)

primitive \nodoc\ _ListBranchesInvalidChain
  fun run(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String)] val,
    idx: USize)
  =>
    try
      (let owner, let repo, let expected) = cases(idx)?
      GetRepositoryBranches._apply_at(
        "https://example.invalid", owner, repo, creds)
        .next[None](this~_after(h, creds, cases, idx, expected))
    else
      h.complete(true)
    end

  fun _after(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String)] val,
    idx: USize,
    expected: String,
    result: (PaginatedList[Branch] | req.RequestError))
  =>
    match \exhaustive\ result
    | let e: req.InvalidURL =>
      h.assert_eq[String](expected, e.message())
      run(h, creds, cases, idx + 1)
    | let e: req.RequestError =>
      h.fail("Expected InvalidURL, got: " + e.message())
      h.complete(false)
    | let _: PaginatedList[Branch] =>
      h.fail("Expected InvalidURL, got PaginatedList")
      h.complete(false)
    end

class \nodoc\ _TestBranchURLValidBoundaries is UnitTest
  fun name(): String => "branches/valid-boundary-segments"

  fun ref apply(h: TestHelper) =>
    for ok in ["a"; "ab"; ".a"; "a."; "..."; "a.b"].values() do
      match \exhaustive\ _BranchURL.list_url("https://example.invalid", ok, ok)
      | let u: String =>
        let expected: String =
          "https://example.invalid/repos/" + ok + "/" + ok + "/branches"
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid list_url for " + ok + ": " + e.message())
      end
      match \exhaustive\ _BranchURL("https://example.invalid", ok, ok, ok)
      | let u: String =>
        let expected: String =
          "https://example.invalid/repos/" + ok + "/" + ok + "/branches/" + ok
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid _BranchURL for " + ok + ": " + e.message())
      end
      match \exhaustive\ _BranchURL.expand_template(
        "https://example.invalid/mock/branches{/branch}", ok)
      | let u: String =>
        h.assert_eq[String]("https://example.invalid/mock/branches/" + ok, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid template for " + ok + ": " + e.message())
      end
    end
    match \exhaustive\ _BranchURL(
      "https://example.invalid", "o", "r", "release/1.x")
    | let u: String =>
      h.assert_eq[String](
        "https://example.invalid/repos/o/r/branches/release%2F1.x", u)
    | let e: req.InvalidURL =>
      h.fail("expected valid slashed branch URL: " + e.message())
    end
    match \exhaustive\ _BranchURL.expand_template(
      "https://example.invalid/mock/branches{/branch}", "release/1.x")
    | let u: String =>
      h.assert_eq[String](
        "https://example.invalid/mock/branches/release%2F1.x", u)
    | let e: req.InvalidURL =>
      h.fail("expected valid slashed branch template URL: " + e.message())
    end

class \nodoc\ iso _TestInvalidBranchTemplateError is UnitTest
  let _name: String
  let _branches_url: String

  new iso create(name': String, branches_url: String) =>
    _name = name'
    _branches_url = branches_url

  fun name(): String => _name

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let creds = _TestDummyCredentials(h)
    try
      let json = _TestRepositoryJSON("x").update("branches_url", _branches_url)
      RepositoryJSONConverter(JSONNav(json), creds)?
        .get_branch("main")
        .next[None](_BranchTemplateErrorAssert~apply(h))
    else
      h.fail("Invalid repository test fixture")
      h.complete(false)
    end

primitive \nodoc\ _BranchTemplateErrorAssert
  fun apply(h: TestHelper, result: BranchOrError) =>
    match \exhaustive\ result
    | let e: req.InvalidURL =>
      h.assert_eq[String](
        "Repository branches_url template does not accept a branch",
        e.message())
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected InvalidURL, got: " + e.message())
      h.complete(false)
    | let _: Branch =>
      h.fail("Expected InvalidURL, got Branch")
      h.complete(false)
    end

class \nodoc\ _TestGetRepositoryTagsInvalidPathSegments is UnitTest
  fun name(): String => "tags/invalid-path-segments"

  fun ref apply(h: TestHelper) =>
    let cases: Array[(String, String, String)] val =
      [ ("", "r", "Owner cannot be empty, \".\", or \"..\"")
        (".", "r", "Owner cannot be empty, \".\", or \"..\"")
        ("..", "r", "Owner cannot be empty, \".\", or \"..\"")
        ("o", "", "Repository cannot be empty, \".\", or \"..\"")
        ("o", ".", "Repository cannot be empty, \".\", or \"..\"")
        ("o", "..", "Repository cannot be empty, \".\", or \"..\"") ]
    h.long_test(2_000_000_000)
    _ListTagsInvalidChain.run(h, _TestDummyCredentials(h), cases, 0)

primitive \nodoc\ _ListTagsInvalidChain
  fun run(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String)] val,
    idx: USize)
  =>
    try
      (let owner, let repo, let expected) = cases(idx)?
      GetRepositoryTags._apply_at("https://example.invalid", owner, repo, creds)
        .next[None](this~_after(h, creds, cases, idx, expected))
    else
      h.complete(true)
    end

  fun _after(
    h: TestHelper,
    creds: req.Credentials,
    cases: Array[(String, String, String)] val,
    idx: USize,
    expected: String,
    result: (PaginatedList[Tag] | req.RequestError))
  =>
    match \exhaustive\ result
    | let e: req.InvalidURL =>
      h.assert_eq[String](expected, e.message())
      run(h, creds, cases, idx + 1)
    | let e: req.RequestError =>
      h.fail("Expected InvalidURL, got: " + e.message())
      h.complete(false)
    | let _: PaginatedList[Tag] =>
      h.fail("Expected InvalidURL, got PaginatedList")
      h.complete(false)
    end

class \nodoc\ _TestTagURLValidBoundaries is UnitTest
  fun name(): String => "tags/valid-boundary-segments"

  fun ref apply(h: TestHelper) =>
    for ok in ["a"; "ab"; ".a"; "a."; "..."; "a.b"].values() do
      match \exhaustive\ _TagURL.list_url("https://example.invalid", ok, ok)
      | let u: String =>
        let expected: String =
          "https://example.invalid/repos/" + ok + "/" + ok + "/tags"
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid tag list_url for " + ok + ": " + e.message())
      end
    end

class \nodoc\ _TestGetTagsAndGetCommit is UnitTest
  fun name(): String => "tags/get-tags-and-get-commit"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48471"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_tag")?, sslctx)
    let commit_url: String = base_url + "/mock/commits/cafe5678"
    let tag_commit =
      JSONObject
        .update("sha", "cafe5678")
        .update("url", commit_url)
    let tag_obj =
      JSONObject
        .update("name", "0.16.0")
        .update("commit", tag_commit)
        .update("zipball_url", base_url + "/zip/0.16.0")
        .update("tarball_url", base_url + "/tar/0.16.0")
    let tags_body: String = JSONArray.push(tag_obj).print()
    let commit_body: String =
      _TestCommitJSON("tagtip").update("sha", "cafe5678").print()
    let responder: _Responder =
      {(request: String)(tags_body, commit_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_tag\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /repos/o/r/tags HTTP/1.1\r\n") then
          "HTTP/1.1 200 OK\r\nContent-Length: " + tags_body.size().string() +
            "\r\n\r\n" + tags_body
        elseif request.at("GET /mock/commits/cafe5678 HTTP/1.1\r\n") then
          "HTTP/1.1 200 OK\r\nContent-Length: " + commit_body.size().string() +
            "\r\n\r\n" + commit_body
        else
          "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n"
        end
      } val
    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        port,
        sslctx,
        responder,
        {()(h, base_url, creds) =>
          GetRepositoryTags._apply_at(base_url, "o", "r", creds)
            .next[None](_TagAssertions~after_tags_fetch_commit(h, base_url))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TagAssertions
  fun after_tags_fetch_commit(
    h: TestHelper,
    base_url: String,
    result: (PaginatedList[Tag] | req.RequestError))
  =>
    match \exhaustive\ result
    | let page: PaginatedList[Tag] =>
      h.assert_eq[USize](1, page.results.size())
      try
        let tag' = page.results(0)?
        h.assert_eq[String]("0.16.0", tag'.name)
        h.assert_eq[String]("cafe5678", tag'.commit_sha)
        h.assert_eq[String](
          base_url + "/mock/commits/cafe5678", tag'.commit_url)
        h.assert_eq[String](base_url + "/zip/0.16.0", tag'.zipball_url)
        h.assert_eq[String](base_url + "/tar/0.16.0", tag'.tarball_url)
        tag'.get_commit().next[None](this~_expect_commit(h))
      else
        h.fail("Missing tag in page")
        h.complete(false)
      end
    | let e: req.RequestError =>
      h.fail("Expected PaginatedList[Tag], got: " + e.message())
      h.complete(false)
    end

  fun _expect_commit(h: TestHelper, result: CommitOrError) =>
    match \exhaustive\ result
    | let commit: Commit =>
      h.assert_eq[String]("cafe5678", commit.sha)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Commit from Tag.get_commit, got: " + e.message())
      h.complete(false)
    end
