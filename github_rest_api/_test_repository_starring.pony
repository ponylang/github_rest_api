use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _StarringTestRepository
  fun apply(
    owner: String,
    name: String,
    creds: req.Credentials)
    : Repository ?
  =>
    let owner_json = _TestUserJSON("x").update("login", owner)
    let json = _TestRepositoryJSON("x")
      .update("owner", owner_json)
      .update("name", name)
    RepositoryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _RepositoryStarringTests
  fun tests(test: PonyTest) =>
    test(_TestStarRepositoryChain)
    test(_TestUnstarRepositoryChain)
    test(_TestCheckRepositoryStarChain)
    test(_TestFollowsNextPage[Repository](
      "repo-starring/authenticated-user-starred-follows-next-page",
      "48497",
      JSONArray.push(_TestRepositoryJSON("first")).print(),
      JSONArray.push(_TestRepositoryJSON("second")).print(),
      "rname_first",
      "rname_second",
      {(repo: Repository): String => repo.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetAuthenticatedUserStarredRepositories._apply_at(base_url, creds)
      } val))
    test(_TestFollowsNextPage[Repository](
      "repo-starring/user-starred-follows-next-page",
      "48498",
      JSONArray.push(_TestRepositoryJSON("first")).print(),
      JSONArray.push(_TestRepositoryJSON("second")).print(),
      "rname_first",
      "rname_second",
      {(repo: Repository): String => repo.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetUserStarredRepositories._apply_at(base_url, "octocat", creds)
      } val))
    test(_TestStarredRepositoryURLValidBoundaries)
    _register_path_segment_tests(test)
    test(_TestInvalidWriteTemplate[req.Deleted](
      "repo-starring/invalid-template/star-repository",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        StarRepository._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "repo-starring/invalid-template/unstar-repository",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        UnstarRepository._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[Bool](
      "repo-starring/invalid-template/check-repository-star",
      {(creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckRepositoryStar._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Repository]](
      "repo-starring/invalid-template/get-user-starred-repositories",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetUserStarredRepositories._apply_at("https://invalid{", "u", creds)
      } val))

  fun _register_path_segment_tests(test: PonyTest) =>
    let bad_segments: Array[(String, String)] val =
      [("empty", ""); ("dot", "."); ("dotdot", "..")]
    let owner_err = "Owner cannot be empty, \".\", or \"..\""
    let repo_err = "Repository cannot be empty, \".\", or \"..\""
    let user_err = "Username cannot be empty, \".\", or \"..\""
    for (desc, bad) in bad_segments.values() do
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/star-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          StarRepository._apply_at("https://example.invalid", bad, "r", creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/star-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          StarRepository._apply_at("https://example.invalid", "o", bad, creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/star-oo-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          try
            _StarringTestRepository(bad, "r", creds)?
              ._star_at("https://example.invalid")
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/star-oo-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          try
            _StarringTestRepository("o", bad, creds)?
              ._star_at("https://example.invalid")
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/unstar-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          UnstarRepository._apply_at(
            "https://example.invalid", bad, "r", creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/unstar-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          UnstarRepository._apply_at(
            "https://example.invalid", "o", bad, creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/unstar-oo-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          try
            _StarringTestRepository(bad, "r", creds)?
              ._unstar_at("https://example.invalid")
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "repo-starring/unstar-oo-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          try
            _StarringTestRepository("o", bad, creds)?
              ._unstar_at("https://example.invalid")
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        } val))
      test(_TestInvalidPathSegmentError[Bool](
        "repo-starring/check-star-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.BoolOrError] =>
          CheckRepositoryStar._apply_at(
            "https://example.invalid", bad, "r", creds)
        } val))
      test(_TestInvalidPathSegmentError[Bool](
        "repo-starring/check-star-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.BoolOrError] =>
          CheckRepositoryStar._apply_at(
            "https://example.invalid", "o", bad, creds)
        } val))
      test(_TestInvalidPathSegmentError[Bool](
        "repo-starring/check-star-oo-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.BoolOrError] =>
          try
            _StarringTestRepository(bad, "r", creds)?
              ._is_starred_at("https://example.invalid")
          else
            Promise[req.BoolOrError] .> apply(req.ConversionFailed)
          end
        } val))
      test(_TestInvalidPathSegmentError[Bool](
        "repo-starring/check-star-oo-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.BoolOrError] =>
          try
            _StarringTestRepository("o", bad, creds)?
              ._is_starred_at("https://example.invalid")
          else
            Promise[req.BoolOrError] .> apply(req.ConversionFailed)
          end
        } val))
      test(_TestInvalidPathSegmentError[PaginatedList[Repository]](
        "repo-starring/user-starred-invalid-username/" + desc,
        user_err,
        {(creds: req.Credentials)(bad)
          : Promise[(PaginatedList[Repository] | req.RequestError)]
        =>
          GetUserStarredRepositories._apply_at(
            "https://example.invalid", bad, creds)
        } val))
      test(_TestInvalidPathSegmentError[PaginatedList[Repository]](
        "repo-starring/user-starred-oo-invalid-username/" + desc,
        user_err,
        {(creds: req.Credentials)(bad)
          : Promise[(PaginatedList[Repository] | req.RequestError)]
        =>
          try
            let data = _TestUserJSON("x").update("login", bad)
            UserJSONConverter(JSONNav(data), creds)?
              ._get_starred_repos_at("https://example.invalid")
          else
            Promise[(PaginatedList[Repository] | req.RequestError)]
              .> apply(req.ConversionFailed)
          end
        } val))
    end

class \nodoc\ _TestStarRepositoryChain is UnitTest
  fun name(): String => "repo-starring/star-204-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48494"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_star")?, sslctx)
    let repo = _StarringTestRepository("octo", "good", creds)?
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_star\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif not request.contains("\r\ncontent-length: 0\r\n") then
          "HTTP/1.1 411 Length Required\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("PUT /user/starred/octo/good HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("PUT /user/starred/octo/missing HTTP/1.1\r\n") then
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
        {()(h, base_url, creds, repo) =>
          StarRepository._apply_at(base_url, "octo", "good", creds)
            .next[None](_StarRepoChain~after_fn_ok(h, base_url, creds, repo))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _StarRepoChain
  fun after_fn_ok(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    repo: Repository,
    result: req.DeletedOrError)
  =>
    match \exhaustive\ result
    | req.Deleted =>
      StarRepository._apply_at(base_url, "octo", "missing", creds)
        .next[None](this~_after_fn_err(h, base_url, repo))
    | let e: req.RequestError =>
      h.fail("Expected Deleted on star 204, got: " + e.message())
      h.complete(false)
    end

  fun _after_fn_err(
    h: TestHelper,
    base_url: String,
    repo: Repository,
    result: req.DeletedOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](404, s.status())
      repo._star_at(base_url)
        .next[None](this~_after_oo_ok(h))
    | req.Deleted =>
      h.fail("Expected UnexpectedStatus on star 404, got Deleted")
      h.complete(false)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus on star 404, got: " + e.message())
      h.complete(false)
    end

  fun _after_oo_ok(h: TestHelper, result: req.DeletedOrError) =>
    match \exhaustive\ result
    | req.Deleted =>
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Deleted on repo.star 204, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestUnstarRepositoryChain is UnitTest
  fun name(): String => "repo-starring/unstar-204-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48495"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_unstar")?, sslctx)
    let repo = _StarringTestRepository("octo", "good", creds)?
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_unstar\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("DELETE /user/starred/octo/good HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("DELETE /user/starred/octo/missing HTTP/1.1\r\n")
        then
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
        {()(h, base_url, creds, repo) =>
          UnstarRepository._apply_at(base_url, "octo", "good", creds)
            .next[None](_UnstarRepoChain~after_fn_ok(h, base_url, creds, repo))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _UnstarRepoChain
  fun after_fn_ok(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    repo: Repository,
    result: req.DeletedOrError)
  =>
    match \exhaustive\ result
    | req.Deleted =>
      UnstarRepository._apply_at(base_url, "octo", "missing", creds)
        .next[None](this~_after_fn_err(h, base_url, repo))
    | let e: req.RequestError =>
      h.fail("Expected Deleted on unstar 204, got: " + e.message())
      h.complete(false)
    end

  fun _after_fn_err(
    h: TestHelper,
    base_url: String,
    repo: Repository,
    result: req.DeletedOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](404, s.status())
      repo._unstar_at(base_url)
        .next[None](this~_after_oo_ok(h))
    | req.Deleted =>
      h.fail("Expected UnexpectedStatus on unstar 404, got Deleted")
      h.complete(false)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus on unstar 404, got: " + e.message())
      h.complete(false)
    end

  fun _after_oo_ok(h: TestHelper, result: req.DeletedOrError) =>
    match \exhaustive\ result
    | req.Deleted =>
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Deleted on repo.unstar 204, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestCheckRepositoryStarChain is UnitTest
  fun name(): String => "repo-starring/check-star-true-false-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48496"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_check")?, sslctx)
    let starred_repo = _StarringTestRepository("octo", "starred", creds)?
    let unstarred_repo = _StarringTestRepository("octo", "unstarred", creds)?
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_check\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /user/starred/octo/starred HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("GET /user/starred/octo/unstarred HTTP/1.1\r\n")
        then
          "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /user/starred/octo/denied HTTP/1.1\r\n") then
          "HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n"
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
        {()(h, base_url, creds, starred_repo, unstarred_repo) =>
          CheckRepositoryStar._apply_at(base_url, "octo", "starred", creds)
            .next[None](_CheckRepoStarChain~after_fn_true(
              h, base_url, creds, starred_repo, unstarred_repo))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _CheckRepoStarChain
  fun after_fn_true(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    starred_repo: Repository,
    unstarred_repo: Repository,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_true(ok, "expected starred true via primitive")
      CheckRepositoryStar._apply_at(base_url, "octo", "unstarred", creds)
        .next[None](this~_after_fn_false(
          h, base_url, creds, starred_repo, unstarred_repo))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_fn_false(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    starred_repo: Repository,
    unstarred_repo: Repository,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_false(ok, "expected unstarred false via primitive")
      CheckRepositoryStar._apply_at(base_url, "octo", "denied", creds)
        .next[None](this~_after_fn_err(
          h, base_url, starred_repo, unstarred_repo))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_fn_err(
    h: TestHelper,
    base_url: String,
    starred_repo: Repository,
    unstarred_repo: Repository,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](403, s.status())
      starred_repo._is_starred_at(base_url)
        .next[None](this~_after_oo_true(h, base_url, unstarred_repo))
    | let ok: Bool =>
      h.fail("Expected UnexpectedStatus on 403, got Bool: " + ok.string())
      h.complete(false)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus on 403, got: " + e.message())
      h.complete(false)
    end

  fun _after_oo_true(
    h: TestHelper,
    base_url: String,
    unstarred_repo: Repository,
    result: req.BoolOrError)
  =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_true(ok, "expected starred true via repo.is_starred")
      unstarred_repo._is_starred_at(base_url)
        .next[None](this~_after_oo_false(h))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_oo_false(h: TestHelper, result: req.BoolOrError) =>
    match \exhaustive\ result
    | let ok: Bool =>
      h.assert_false(ok, "expected unstarred false via repo.is_starred")
      h.complete(true)
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

class \nodoc\ _TestStarredRepositoryURLValidBoundaries is UnitTest
  fun name(): String => "repo-starring/starred-url-valid-boundaries"

  fun ref apply(h: TestHelper) =>
    for ok in ["a"; "ab"; ".a"; "a."; "..."; "a.b"; "..a"; ".github"].values()
    do
      match \exhaustive\ _StarredRepositoryURL(
        "https://example.invalid", ok, ok)
      | let u: String =>
        let expected: String =
          "https://example.invalid/user/starred/" + ok + "/" + ok
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid _StarredRepositoryURL for " + ok + ": " +
          e.message())
      end
      match \exhaustive\ _UserStarredRepositoriesURL(
        "https://example.invalid", ok)
      | let u: String =>
        let expected: String =
          "https://example.invalid/users/" + ok + "/starred"
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid _UserStarredRepositoriesURL for " + ok + ": " +
          e.message())
      end
    end

class \nodoc\ iso _TestInvalidPathSegmentError[A: Any val] is UnitTest
  let _name: String
  let _expected: String
  let _invoke: {(req.Credentials): Promise[(A | req.RequestError)]} val

  new iso create(
    name': String,
    expected: String,
    invoke: {(req.Credentials): Promise[(A | req.RequestError)]} val)
  =>
    _name = name'
    _expected = expected
    _invoke = invoke

  fun name(): String => _name

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let expected = _expected
    _invoke(_TestDummyCredentials(h)).next[None](
      {(result: (A | req.RequestError)) =>
        match result
        | let e: req.InvalidURL =>
          h.assert_eq[String](expected, e.message())
          h.complete(true)
        | let e: req.RequestError =>
          h.fail("Expected InvalidURL, got: " + e.message())
          h.complete(false)
        else
          h.fail("Expected InvalidURL, got success")
          h.complete(false)
        end
      })
