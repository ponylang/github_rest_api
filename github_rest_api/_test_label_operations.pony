use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _LabelTestRepository
  fun apply(base_url: String, creds: req.Credentials): Repository ? =>
    let json = _TestRepositoryJSON("x")
      .update("labels_url", base_url + "/mock/labels{/name}")
    RepositoryJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _LabelTestIssue
  fun apply(base_url: String, creds: req.Credentials): Issue ? =>
    let json = _IssueWriteResponse.json(base_url, "open")
      .update("labels_url", base_url + "/mock/issue-labels{/name}")
    IssueJSONConverter(JSONNav(json), creds)?

primitive \nodoc\ _LabelOperationTests
  fun tests(test: PonyTest) =>
    test(_TestFollowsNextPage[Label](
      "labels/issue-labels-follows-next-page",
      "48389",
      JSONArray.push(_TestLabelJSON("first")).print(),
      JSONArray.push(_TestLabelJSON("second")).print(),
      "lname_first",
      "lname_second",
      {(label: Label): String => label.name } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetIssueLabels._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestLabelOperationsWorkflow)
    test(_TestValidLabelName)
    test(_TestInvalidLabelName[Label](
      "labels/invalid-template/repo-get-label-no-name-var",
      {(creds: req.Credentials): Promise[LabelOrError] =>
        try
          let json = _TestRepositoryJSON("x")
            .update("labels_url", "https://example.invalid/mock/labels")
          RepositoryJSONConverter(JSONNav(json), creds)?.get_label("bug")
        else
          Promise[LabelOrError] .> apply(req.ConversionFailed)
        end
      } val,
      "Repository labels_url template does not accept a label name"))
    test(_TestInvalidLabelName[req.Deleted](
      "labels/invalid-template/repo-delete-label-no-name-var",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          let json = _TestRepositoryJSON("x")
            .update("labels_url", "https://example.invalid/mock/labels")
          RepositoryJSONConverter(JSONNav(json), creds)?.delete_label("bug")
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val,
      "Repository labels_url template does not accept a label name"))
    test(_TestInvalidWriteTemplate[Label](
      "labels/invalid-template/get-label",
      {(creds: req.Credentials): Promise[LabelOrError] =>
        GetLabel._apply_at("https://invalid{", "o", "r", "bug", creds)
      } val))
    test(_TestInvalidWriteTemplate[Label](
      "labels/invalid-template/update-label",
      {(creds: req.Credentials): Promise[LabelOrError] =>
        UpdateLabel._apply_at("https://invalid{", "o", "r", "bug", creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "labels/invalid-template/delete-label",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteLabel._apply_at("https://invalid{", "o", "r", "bug", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Label]](
      "labels/invalid-template/get-repository-labels",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetRepositoryLabels._apply_at("https://invalid{", "o", "r", creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Label]](
      "labels/invalid-template/get-issue-labels",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetIssueLabels._apply_at("https://invalid{", "o", "r", 7, creds)
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "labels/invalid-template/remove-all-issue-labels",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        RemoveAllIssueLabels._apply_at("https://invalid{", "o", "r", 7, creds)
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Label]](
      "labels/invalid-template/repo-get-labels",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          _LabelTestRepository("https://invalid{", creds)?.get_labels()
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[Label](
      "labels/invalid-template/repo-get-label",
      {(creds: req.Credentials): Promise[LabelOrError] =>
        try
          _LabelTestRepository("https://invalid{", creds)?.get_label("bug")
        else
          Promise[LabelOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[PaginatedList[Label]](
      "labels/invalid-template/issue-get-labels",
      {(creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          _LabelTestIssue("https://invalid{", creds)?.get_labels()
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "labels/invalid-template/issue-remove-all-labels",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _LabelTestIssue("https://invalid{", creds)?.remove_all_labels()
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "labels/invalid-template/repo-delete-label",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _LabelTestRepository("https://invalid{", creds)?.delete_label("bug")
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidLabelName[Label](
      "labels/invalid-template/repo-get-label-fragment-var",
      {(creds: req.Credentials): Promise[LabelOrError] =>
        try
          let json =
            _TestRepositoryJSON("x").update(
              "labels_url", "https://example.invalid/mock/labels{#name}")
          RepositoryJSONConverter(JSONNav(json), creds)?.get_label("bug")
        else
          Promise[LabelOrError] .> apply(req.ConversionFailed)
        end
      } val,
      "Repository labels_url template does not accept a label name"))
    for bad in [""; "."; ".."].values() do
      let tag' =
        if bad == "" then
          "empty"
        elseif bad == "." then
          "dot"
        else
          "dotdot"
        end
      test(_TestInvalidLabelName[Label](
        "labels/invalid-name/get-label/" + tag',
        {(creds: req.Credentials): Promise[LabelOrError] =>
          GetLabel._apply_at("https://example.invalid", "o", "r", bad, creds)
        } val))
      test(_TestInvalidLabelName[Label](
        "labels/invalid-name/update-label/" + tag',
        {(creds: req.Credentials): Promise[LabelOrError] =>
          UpdateLabel._apply_at(
            "https://example.invalid", "o", "r", bad, creds)
        } val))
      test(_TestInvalidLabelName[req.Deleted](
        "labels/invalid-name/delete-label/" + tag',
        {(creds: req.Credentials): Promise[req.DeletedOrError] =>
          DeleteLabel._apply_at(
            "https://example.invalid", "o", "r", bad, creds)
        } val))
      test(_TestInvalidLabelName[Label](
        "labels/invalid-name/repo-get-label/" + tag',
        {(creds: req.Credentials): Promise[LabelOrError] =>
          try
            _LabelTestRepository("https://example.invalid", creds)?
              .get_label(bad)
          else
            Promise[LabelOrError] .> apply(req.ConversionFailed)
          end
        } val))
      test(_TestInvalidLabelName[req.Deleted](
        "labels/invalid-name/repo-delete-label/" + tag',
        {(creds: req.Credentials): Promise[req.DeletedOrError] =>
          try
            _LabelTestRepository("https://example.invalid", creds)?
              .delete_label(bad)
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end

class \nodoc\ _TestLabelOperationsWorkflow is UnitTest
  fun name(): String => "labels/get-update-delete-and-remove-all"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48390"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root), _TestToken("ghp_label")?, sslctx)
    let repo = _LabelTestRepository(base_url, creds)?
    let issue = _LabelTestIssue(base_url, creds)?
    let responder: _Responder =
      {(request: String)(base_url): String =>
        if not request.contains("\r\nauthorization: Bearer ghp_label\r\n")
        then
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
        elseif request.at("GET /mock/labels/bug HTTP/1.1\r\n") then
          _LabelWriteResponse(
            base_url + "/label/returned", "bug", "d73a4a", "Broken")
        elseif request.at("PATCH /label/returned HTTP/1.1\r\n") and
          _TestWriteBodyMatches(
            request,
            """
            {"new_name":"defect",
             "color":"00ff00",
             "description":"Confirmed bug"}
            """)
        then
          _LabelWriteResponse(
            base_url + "/label/updated", "defect", "00ff00", "Confirmed bug")
        elseif request.at("DELETE /label/updated HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
        elseif request.at("DELETE /mock/issue-labels HTTP/1.1\r\n") then
          "HTTP/1.1 204 No Content\r\n\r\n"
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
        {()(h, repo, issue) =>
          repo.get_label("bug")
            .next[None](_UpdateDeleteAndClearLabels~apply(h, issue))
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _LabelWriteResponse
  fun apply(
    url: String,
    name: String,
    color: String,
    description: String)
    : String
  =>
    let data = _TestLabelJSON("x")
      .update("url", url)
      .update("name", name)
      .update("color", color)
      .update("description", description)
      .print()
    "HTTP/1.1 200 OK\r\nContent-Length: " + data.size().string() +
      "\r\n\r\n" + consume data

primitive \nodoc\ _UpdateDeleteAndClearLabels
  fun apply(h: TestHelper, issue: Issue, result: LabelOrError) =>
    match \exhaustive\ result
    | let label: Label =>
      h.assert_eq[String]("bug", label.name)
      h.assert_eq[String]("d73a4a", label.color)
      label.update("defect", "00ff00", "Confirmed bug")
        .next[None](this~_after_update(h, issue, label))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_update(
    h: TestHelper,
    issue: Issue,
    original: Label,
    result: LabelOrError)
  =>
    match \exhaustive\ result
    | let updated: Label =>
      h.assert_eq[String]("defect", updated.name)
      h.assert_eq[String]("00ff00", updated.color)
      match updated.description
      | let d: String => h.assert_eq[String]("Confirmed bug", d)
      else h.fail("expected updated description")
      end
      h.assert_eq[String]("bug", original.name)
      h.assert_eq[String]("d73a4a", original.color)
      updated.delete().next[None](this~_after_delete(h, issue))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_delete(h: TestHelper, issue: Issue, result: req.DeletedOrError) =>
    match \exhaustive\ result
    | req.Deleted =>
      issue.remove_all_labels().next[None](this~_after_clear(h))
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

  fun _after_clear(h: TestHelper, result: req.DeletedOrError) =>
    match \exhaustive\ result
    | req.Deleted => h.complete(true)
    | let e: req.RequestError =>
      h.fail(e.message())
      h.complete(false)
    end

class \nodoc\ _TestValidLabelName is UnitTest
  fun name(): String => "labels/valid-label-name-boundaries"

  fun ref apply(h: TestHelper) =>
    for ok in ["a"; "p1"; ".a"; "a."; "..."; "v1.0"].values() do
      match \exhaustive\ _ValidPathSegment.check("Label name", ok)
      | None => None
      | let e: req.InvalidURL =>
        h.fail("expected valid " + ok + ", got: " + e.message())
      end
    end
    for bad in [""; "."; ".."].values() do
      match \exhaustive\ _ValidPathSegment.check("Label name", bad)
      | let e: req.InvalidURL =>
        h.assert_eq[String](
          "Label name cannot be empty, \".\", or \"..\"", e.message())
      | None =>
        h.fail("expected invalid: " + bad)
      end
    end

class \nodoc\ iso _TestInvalidLabelName[A: Any val] is UnitTest
  let _name: String
  let _invoke: {(req.Credentials): Promise[(A | req.RequestError)]} val
  let _expected: String

  new iso create(
    name': String,
    invoke: {(req.Credentials): Promise[(A | req.RequestError)]} val,
    expected: String = "Label name cannot be empty, \".\", or \"..\"")
  =>
    _name = name'
    _invoke = invoke
    _expected = expected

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
