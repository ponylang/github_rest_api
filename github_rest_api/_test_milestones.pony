use ct = "constrained_types"
use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _MilestoneTestRepository
  fun apply(base_url: String, creds: req.Credentials): Repository ? =>
    let json =
      _TestRepositoryJSON("x").update(
        "milestones_url", base_url + "/mock/milestones{/number}")
    RepositoryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _MilestoneTestFixture
  fun apply(base_url: String, creds: req.Credentials): Milestone ? =>
    let json =
      _TestMilestoneJSON("x")
        .update("url", base_url + "/mock/milestones/42")
        .update("labels_url", base_url + "/mock/milestones/42/labels")
    MilestoneJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _MilestoneTests
  fun tests(test: PonyTest) =>
    test(_TestFollowsNextPage[Milestone](
      "milestones/list-follows-next-page",
      "48538",
      JSONArray.push(_TestMilestoneJSON("first")).print(),
      JSONArray.push(_TestMilestoneJSON("second")).print(),
      "mtitle_first",
      "mtitle_second",
      {(m: Milestone): String => m.title } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        GetRepositoryMilestones._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestFollowsNextPage[Milestone](
      "milestones/oo-list-follows-next-page",
      "48545",
      JSONArray.push(_TestMilestoneJSON("first")).print(),
      JSONArray.push(_TestMilestoneJSON("second")).print(),
      "mtitle_first",
      "mtitle_second",
      {(m: Milestone): String => m.title } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        try
          _MilestoneTestRepository(base_url, creds)?.get_milestones()
        else
          Promise[(PaginatedList[Milestone] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestGetMilestoneChain)
    test(_TestCreateMilestoneChain)
    test(_TestUpdateMilestoneChain)
    test(_TestDeleteMilestoneChain)
    test(_TestFollowsNextPage[Label](
      "milestones/labels-follows-next-page",
      "48543",
      JSONArray.push(_TestLabelJSON("first")).print(),
      JSONArray.push(_TestLabelJSON("second")).print(),
      "lname_first",
      "lname_second",
      {(lbl: Label): String => lbl.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetMilestoneLabels._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestFollowsNextPage[Label](
      "milestones/oo-labels-follows-next-page",
      "48544",
      JSONArray.push(_TestLabelJSON("first")).print(),
      JSONArray.push(_TestLabelJSON("second")).print(),
      "lname_first",
      "lname_second",
      {(lbl: Label): String => lbl.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          _MilestoneTestFixture(base_url, creds)?.get_labels()
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestMilestoneListQueryParams)
    test(_TestMilestoneURLValidBoundaries)
    _register_path_segment_tests(test)
    _register_invalid_template_tests(test)

  fun _register_path_segment_tests(test: PonyTest) =>
    let bad_segments: Array[(String, String)] val =
      [("empty", ""); ("dot", "."); ("dotdot", "..")]
    let owner_err = "Owner cannot be empty, \".\", or \"..\""
    let repo_err = "Repository cannot be empty, \".\", or \"..\""
    for (desc, bad) in bad_segments.values() do
      test(_TestInvalidPathSegmentError[PaginatedList[Milestone]](
        "milestones/list-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[(PaginatedList[Milestone] | req.RequestError)]
        =>
          GetRepositoryMilestones._apply_at(
            "https://example.invalid", bad, "r", creds)
        } val))
      test(_TestInvalidPathSegmentError[PaginatedList[Milestone]](
        "milestones/list-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[(PaginatedList[Milestone] | req.RequestError)]
        =>
          GetRepositoryMilestones._apply_at(
            "https://example.invalid", "o", bad, creds)
        } val))
      test(_TestInvalidPathSegmentError[Milestone](
        "milestones/get-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[MilestoneOrError] =>
          GetMilestone._apply_at(
            "https://example.invalid", bad, "r", 1, creds)
        } val))
      test(_TestInvalidPathSegmentError[Milestone](
        "milestones/get-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[MilestoneOrError] =>
          GetMilestone._apply_at(
            "https://example.invalid", "o", bad, 1, creds)
        } val))
      test(_TestInvalidPathSegmentError[Milestone](
        "milestones/create-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[MilestoneOrError] =>
          CreateMilestone._apply_at(
            "https://example.invalid", bad, "r", "v1", creds)
        } val))
      test(_TestInvalidPathSegmentError[Milestone](
        "milestones/create-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[MilestoneOrError] =>
          CreateMilestone._apply_at(
            "https://example.invalid", "o", bad, "v1", creds)
        } val))
      test(_TestInvalidPathSegmentError[Milestone](
        "milestones/update-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[MilestoneOrError] =>
          UpdateMilestone._apply_at(
            "https://example.invalid", bad, "r", 1, creds)
        } val))
      test(_TestInvalidPathSegmentError[Milestone](
        "milestones/update-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[MilestoneOrError] =>
          UpdateMilestone._apply_at(
            "https://example.invalid", "o", bad, 1, creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "milestones/delete-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          DeleteMilestone._apply_at(
            "https://example.invalid", bad, "r", 1, creds)
        } val))
      test(_TestInvalidPathSegmentError[req.Deleted](
        "milestones/delete-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad): Promise[req.DeletedOrError] =>
          DeleteMilestone._apply_at(
            "https://example.invalid", "o", bad, 1, creds)
        } val))
      test(_TestInvalidPathSegmentError[PaginatedList[Label]](
        "milestones/labels-invalid-owner/" + desc,
        owner_err,
        {(creds: req.Credentials)(bad)
          : Promise[(PaginatedList[Label] | req.RequestError)]
        =>
          GetMilestoneLabels._apply_at(
            "https://example.invalid", bad, "r", 1, creds)
        } val))
      test(_TestInvalidPathSegmentError[PaginatedList[Label]](
        "milestones/labels-invalid-repo/" + desc,
        repo_err,
        {(creds: req.Credentials)(bad)
          : Promise[(PaginatedList[Label] | req.RequestError)]
        =>
          GetMilestoneLabels._apply_at(
            "https://example.invalid", "o", bad, 1, creds)
        } val))
    end

  fun _register_invalid_template_tests(test: PonyTest) =>
    test(_TestInvalidWriteTemplate[PaginatedList[Milestone]](
      "milestones/invalid-template/get-repository-milestones",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        GetRepositoryMilestones._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[Milestone](
      "milestones/invalid-template/get-milestone",
      {(creds: req.Credentials): Promise[MilestoneOrError] =>
        GetMilestone._apply_at("https://invalid{", "o", "r", 1, creds)
      } val))
    test(_TestInvalidWriteTemplate[Milestone](
      "milestones/invalid-template/create-milestone",
      {(creds: req.Credentials): Promise[MilestoneOrError] =>
        CreateMilestone._apply_at("https://invalid{", "o", "r", "v1", creds)
      } val))
    test(_TestInvalidWriteTemplate[Milestone](
      "milestones/invalid-template/update-milestone",
      {(creds: req.Credentials): Promise[MilestoneOrError] =>
        UpdateMilestone._apply_at("https://invalid{", "o", "r", 1, creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "milestones/invalid-template/delete-milestone",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteMilestone._apply_at("https://invalid{", "o", "r", 1, creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Label]](
      "milestones/invalid-template/get-milestone-labels",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetMilestoneLabels._apply_at("https://invalid{", "o", "r", 1, creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Milestone]](
      "milestones/invalid-template/repo-get-milestones",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        try
          _MilestoneTestRepository("https://invalid{", creds)?.get_milestones()
        else
          Promise[(PaginatedList[Milestone] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[Milestone](
      "milestones/invalid-template/repo-create-milestone",
      {(creds: req.Credentials): Promise[MilestoneOrError] =>
        try
          _MilestoneTestRepository("https://invalid{", creds)?
            .create_milestone("v1")
        else
          Promise[MilestoneOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[Milestone](
      "milestones/invalid-template/repo-get-milestone-unparseable",
      {(creds: req.Credentials): Promise[MilestoneOrError] =>
        try
          _MilestoneTestRepository("https://invalid{", creds)?.get_milestone(1)
        else
          Promise[MilestoneOrError] .> apply(req.ConversionFailed)
        end
      } val))
    let missing_err =
      "Repository milestones_url template does not accept a milestone number"
    let bad_templates: Array[(String, String)] val =
      [ ("missing-var", "https://example.invalid/repos/o/r/milestones")
        ("wrong-var", "https://example.invalid/repos/o/r/milestones{/other}")
        ("fragment-bypass",
          "https://example.invalid/repos/o/r/milestones{#number}") ]
    for (desc, tpl) in bad_templates.values() do
      test(_TestInvalidPathSegmentError[Milestone](
        "milestones/invalid-template/repo-get-milestone/" + desc,
        missing_err,
        {(creds: req.Credentials)(tpl): Promise[MilestoneOrError] =>
          try
            let json = _TestRepositoryJSON("x").update("milestones_url", tpl)
            RepositoryJSONConverter(JSONNav(json), creds)?.get_milestone(1)
          else
            Promise[MilestoneOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

class \nodoc\ _TestGetMilestoneChain is UnitTest
  fun name(): String => "milestones/get-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48539"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_msget")?, sslctx)
    let repo = _MilestoneTestRepository(base_url, creds)?
    let ok_body: String = _TestMilestoneJSON("found").print()
    let responder: _Responder =
      {(request: String)(ok_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_msget\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /repos/o/r/milestones/7 HTTP/1.1\r\n") or
          request.at("GET /mock/milestones/7 HTTP/1.1\r\n")
        then
          "HTTP/1.1 200 OK\r\nContent-Length: " + ok_body.size().string() +
            "\r\n\r\n" + ok_body
        elseif request.at("GET /repos/o/r/milestones/999 HTTP/1.1\r\n") then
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
          GetMilestone._apply_at(base_url, "o", "r", 7, creds)
            .next[None](_GetMilestoneChain~after_fn_ok(
              h, base_url, creds, repo))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _GetMilestoneChain
  fun after_fn_ok(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    repo: Repository,
    result: MilestoneOrError)
  =>
    match \exhaustive\ result
    | let m: Milestone =>
      h.assert_eq[String]("mtitle_found", m.title)
      GetMilestone._apply_at(base_url, "o", "r", 999, creds)
        .next[None](this~_after_fn_err(h, repo))
    | let e: req.RequestError =>
      h.fail("Expected Milestone on 200, got: " + e.message())
      h.complete(false)
    end

  fun _after_fn_err(
    h: TestHelper,
    repo: Repository,
    result: MilestoneOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](404, s.status())
      repo.get_milestone(7).next[None](this~_after_oo_ok(h))
    | let m: Milestone =>
      h.fail("Expected UnexpectedStatus on 404, got Milestone: " + m.title)
      h.complete(false)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus on 404, got: " + e.message())
      h.complete(false)
    end

  fun _after_oo_ok(h: TestHelper, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let m: Milestone =>
      h.assert_eq[String]("mtitle_found", m.title)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Milestone on OO 200, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestCreateMilestoneChain is UnitTest
  fun name(): String => "milestones/create-201-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48540"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_mscreate")?, sslctx)
    let repo = _MilestoneTestRepository(base_url, creds)?
    let created_body: String = _TestMilestoneJSON("created").print()
    let responder: _Responder =
      {(request: String)(created_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_mscreate\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("POST /repos/o/r/milestones HTTP/1.1\r\n") or
          request.at("POST /mock/milestones HTTP/1.1\r\n")
        then
          if request.contains("\"dup\"") then
            "HTTP/1.1 422 Unprocessable Entity\r\nContent-Length: 0\r\n\r\n"
          else
            "HTTP/1.1 201 Created\r\nContent-Length: " +
              created_body.size().string() + "\r\n\r\n" + created_body
          end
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
          CreateMilestone._apply_at(base_url, "o", "r", "v1", creds)
            .next[None](_CreateMilestoneChain~after_fn_ok(
              h, base_url, creds, repo))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _CreateMilestoneChain
  fun after_fn_ok(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    repo: Repository,
    result: MilestoneOrError)
  =>
    match \exhaustive\ result
    | let m: Milestone =>
      h.assert_eq[String]("mtitle_created", m.title)
      CreateMilestone._apply_at(base_url, "o", "r", "dup", creds)
        .next[None](this~_after_fn_err(h, repo))
    | let e: req.RequestError =>
      h.fail("Expected Milestone on 201, got: " + e.message())
      h.complete(false)
    end

  fun _after_fn_err(
    h: TestHelper,
    repo: Repository,
    result: MilestoneOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](422, s.status())
      repo.create_milestone("v1").next[None](this~_after_oo_ok(h))
    | let m: Milestone =>
      h.fail("Expected UnexpectedStatus on 422, got Milestone: " + m.title)
      h.complete(false)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus on 422, got: " + e.message())
      h.complete(false)
    end

  fun _after_oo_ok(h: TestHelper, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let m: Milestone =>
      h.assert_eq[String]("mtitle_created", m.title)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Milestone on OO 201, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestUpdateMilestoneChain is UnitTest
  fun name(): String => "milestones/update-200-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48541"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_msupd")?, sslctx)
    let ms = _MilestoneTestFixture(base_url, creds)?
    let updated_body: String = _TestMilestoneJSON("updated").print()
    let responder: _Responder =
      {(request: String)(updated_body): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_msupd\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("PATCH /repos/o/r/milestones/42 HTTP/1.1\r\n") or
          request.at("PATCH /mock/milestones/42 HTTP/1.1\r\n")
        then
          if request.contains("\"bad\"") then
            "HTTP/1.1 422 Unprocessable Entity\r\nContent-Length: 0\r\n\r\n"
          else
            "HTTP/1.1 200 OK\r\nContent-Length: " +
              updated_body.size().string() + "\r\n\r\n" + updated_body
          end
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
        {()(h, base_url, creds, ms) =>
          UpdateMilestone._apply_at(
            base_url, "o", "r", 42, creds where title = "v2")
            .next[None](_UpdateMilestoneChain~after_fn_ok(
              h, base_url, creds, ms))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _UpdateMilestoneChain
  fun after_fn_ok(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    ms: Milestone,
    result: MilestoneOrError)
  =>
    match \exhaustive\ result
    | let m: Milestone =>
      h.assert_eq[String]("mtitle_updated", m.title)
      UpdateMilestone._apply_at(
        base_url, "o", "r", 42, creds where title = "bad")
        .next[None](this~_after_fn_err(h, ms))
    | let e: req.RequestError =>
      h.fail("Expected Milestone on 200, got: " + e.message())
      h.complete(false)
    end

  fun _after_fn_err(
    h: TestHelper,
    ms: Milestone,
    result: MilestoneOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](422, s.status())
      ms.update(where new_title = "v2").next[None](this~_after_oo_ok(h))
    | let m: Milestone =>
      h.fail("Expected UnexpectedStatus on 422, got Milestone: " + m.title)
      h.complete(false)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus on 422, got: " + e.message())
      h.complete(false)
    end

  fun _after_oo_ok(h: TestHelper, result: MilestoneOrError) =>
    match \exhaustive\ result
    | let m: Milestone =>
      h.assert_eq[String]("mtitle_updated", m.title)
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Milestone on OO 200, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestDeleteMilestoneChain is UnitTest
  fun name(): String => "milestones/delete-204-and-error"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48542"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_msdel")?, sslctx)
    let ms = _MilestoneTestFixture(base_url, creds)?
    let responder: _Responder =
      {(request: String): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_msdel\r\n") then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("DELETE /repos/o/r/milestones/42 HTTP/1.1\r\n") or
          request.at("DELETE /mock/milestones/42 HTTP/1.1\r\n")
        then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("DELETE /repos/o/r/milestones/999 HTTP/1.1\r\n") then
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
        {()(h, base_url, creds, ms) =>
          DeleteMilestone._apply_at(base_url, "o", "r", 42, creds)
            .next[None](_DeleteMilestoneChain~after_fn_ok(
              h, base_url, creds, ms))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _DeleteMilestoneChain
  fun after_fn_ok(
    h: TestHelper,
    base_url: String,
    creds: req.Credentials,
    ms: Milestone,
    result: req.DeletedOrError)
  =>
    match \exhaustive\ result
    | req.Deleted =>
      DeleteMilestone._apply_at(base_url, "o", "r", 999, creds)
        .next[None](this~_after_fn_err(h, ms))
    | let e: req.RequestError =>
      h.fail("Expected Deleted on 204, got: " + e.message())
      h.complete(false)
    end

  fun _after_fn_err(
    h: TestHelper,
    ms: Milestone,
    result: req.DeletedOrError)
  =>
    match \exhaustive\ result
    | let s: req.UnexpectedStatus =>
      h.assert_eq[U16](404, s.status())
      ms.delete().next[None](this~_after_oo_ok(h))
    | req.Deleted =>
      h.fail("Expected UnexpectedStatus on 404, got Deleted")
      h.complete(false)
    | let e: req.RequestError =>
      h.fail("Expected UnexpectedStatus on 404, got: " + e.message())
      h.complete(false)
    end

  fun _after_oo_ok(h: TestHelper, result: req.DeletedOrError) =>
    match \exhaustive\ result
    | req.Deleted =>
      h.complete(true)
    | let e: req.RequestError =>
      h.fail("Expected Deleted on OO 204, got: " + e.message())
      h.complete(false)
    end

class \nodoc\ _TestMilestoneListQueryParams is UnitTest
  fun name(): String => "milestones/list-query-params"

  fun ref apply(h: TestHelper) =>
    let open_state: MilestoneState = StateOpen
    let closed_state: MilestoneState = StateClosed
    let all_state: MilestoneState = StateAll
    h.assert_eq[String](
      "?state=open&sort=due_on&direction=asc",
      _MilestoneListQueryParams(open_state, SortByDueOn, SortAscending, None))
    h.assert_eq[String](
      "?state=closed&sort=completeness&direction=desc",
      _MilestoneListQueryParams(
        closed_state, SortByCompleteness, SortDescending, None))
    match \exhaustive\ MakePerPage(25)
    | let size: PerPage =>
      h.assert_eq[String](
        "?state=all&sort=due_on&direction=desc&per_page=25",
        _MilestoneListQueryParams(
          all_state, SortByDueOn, SortDescending, size))
    | let _: ct.ValidationFailure =>
      h.fail("MakePerPage(25) failed")
    end

class \nodoc\ _TestMilestoneURLValidBoundaries is UnitTest
  fun name(): String => "milestones/url-valid-boundaries"

  fun ref apply(h: TestHelper) =>
    for ok in ["a"; "ab"; ".a"; "a."; "..."; "a.b"; "..a"; ".github"].values()
    do
      match \exhaustive\ _MilestoneURL.list_url(
        "https://example.invalid", ok, ok)
      | let u: String =>
        let expected: String =
          "https://example.invalid/repos/" + ok + "/" + ok + "/milestones"
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid list_url for " + ok + ": " + e.message())
      end
      match \exhaustive\ _MilestoneURL.item_url(
        "https://example.invalid", ok, ok, 42)
      | let u: String =>
        let expected: String =
          "https://example.invalid/repos/" + ok + "/" + ok + "/milestones/42"
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid item_url for " + ok + ": " + e.message())
      end
      match \exhaustive\ _MilestoneURL.labels_url(
        "https://example.invalid", ok, ok, 42)
      | let u: String =>
        let expected: String =
          "https://example.invalid/repos/" + ok + "/" + ok +
            "/milestones/42/labels"
        h.assert_eq[String](expected, u)
      | let e: req.InvalidURL =>
        h.fail("expected valid labels_url for " + ok + ": " + e.message())
      end
    end
    match \exhaustive\ _MilestoneURL.expand_template(
      "https://example.invalid/repos/o/r/milestones{/number}", 42)
    | let u: String =>
      h.assert_eq[String](
        "https://example.invalid/repos/o/r/milestones/42", u)
    | let e: req.InvalidURL =>
      h.fail("expected valid expand_template: " + e.message())
    end
