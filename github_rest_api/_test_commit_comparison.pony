use "json"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _ComparisonFixture
  fun repo(template: String, creds: req.Credentials): Repository ? =>
    let obj = _TestRepositoryJSON("repo").update("compare_url", template)
    RepositoryJSONConverter(JSONNav(obj), creds)?

  fun first(): JSONObject =>
    JSONObject
      .update("url", "api")
      .update("html_url", "web")
      .update("permalink_url", "fixed")
      .update("diff_url", "diff")
      .update("patch_url", "patch")
      .update("status", "diverged")
      .update("ahead_by", I64(2))
      .update("behind_by", I64(3))
      .update("total_commits", I64(2))
      .update("base_commit", _TestCommitSummaryJSON("base"))
      .update("merge_base_commit", _TestCommitSummaryJSON("merge"))
      .update("commits", JSONArray.push(_TestCommitSummaryJSON("one")))
      .update("files", JSONArray.push(_TestCommitFileJSON("file")))

  fun second(): JSONObject =>
    first().remove("files")
      .update("commits", JSONArray.push(_TestCommitSummaryJSON("two")))

primitive \nodoc\ _CommitComparisonTests
  fun tests(test: PonyTest) =>
    test(_TestComparisonFields)
    test(_TestComparisonErrors)
    test(_TestComparisonConversionFailure)
    test(_TestComparisonPrevious)
    test(_TestFollowsNextPage[CommitSummary](
      "compare-commits/next-page",
      "48642",
      _ComparisonFixture.first().print(),
      _ComparisonFixture.second().print(),
      "cssha_one",
      "cssha_two",
      {(c: CommitSummary): String => c.sha } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        CompareCommits._apply_at(base_url, "o", "r", "a", "b", creds)
          .next[(PaginatedList[CommitSummary] | req.RequestError)](
            {(result: CommitComparisonOrError)
              : (PaginatedList[CommitSummary] | req.RequestError)
            =>
              match \exhaustive\ result
              | let c: CommitComparison => c.commits
              | let e: req.RequestError => e
              end
            })
      } val))
    test(_TestInvalidWriteTemplate[CommitComparison](
      "compare-commits/invalid-template",
      {(creds: req.Credentials): Promise[CommitComparisonOrError] =>
        CompareCommits._apply_at("https://bad{", "o", "r", "a", "b", creds)
      } val))
    let templates: Array[(String, String)] val =
      [ ("missing-base", "{head}")
        ("missing-head", "{base}")
        ("query", "{base}...{head}?page=2")
        ("fragment", "{base}#{head}")
        ("malformed", "{base}...{head") ]
    for (label, suffix) in templates.values() do
      test(_TestInvalidWriteTemplate[CommitComparison](
        "compare-commits/template/" + label,
        {(creds: req.Credentials)(suffix): Promise[CommitComparisonOrError] =>
          try
            _ComparisonFixture.repo("https://example.invalid/" + suffix, creds)?
              .compare_commits("a", "b")
          else
            Promise[CommitComparisonOrError] .> apply(req.ConversionFailed)
          end
        } val))
    end
    let segments: Array[(String, String)] val =
      [("empty", ""); ("dot", "."); ("dotdot", "..")]
    for (desc, bad) in segments.values() do
      let fields: Array[String] val = ["Owner"; "Repository"; "Base"; "Head"]
      for field in fields.values() do
        test(_TestInvalidPathSegmentError[CommitComparison](
          "compare-commits/invalid/" + field + "/" + desc,
          field + " cannot be empty, \".\", or \"..\"",
          {(creds: req.Credentials)(field, bad)
            : Promise[CommitComparisonOrError]
          =>
            CompareCommits._apply_at(
              "https://example.invalid",
              if field == "Owner" then bad else "o" end,
              if field == "Repository" then bad else "r" end,
              if field == "Base" then bad else "a" end,
              if field == "Head" then bad else "b" end,
              creds)
          } val))
      end
    end

class \nodoc\ _TestComparisonFields is UnitTest
  fun name(): String => "compare-commits/fields"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let commits = JSONArray
      .push(_TestCommitSummaryJSON("one"))
      .push(_TestCommitSummaryJSON("two"))
    let files = JSONArray
      .push(_TestCommitFileJSON("file"))
      .push(_TestCommitFileJSON("other"))
    let first = _ComparisonFixture.first()
      .update("ahead_by", I64(4))
      .update("total_commits", I64(4))
      .update("commits", commits)
      .update("files", files)
    let c = CommitComparisonJSONConverter(JSONNav(first), "", creds)?
    h.assert_eq[String]("api", c.url)
    h.assert_eq[String]("web", c.html_url)
    h.assert_eq[String]("fixed", c.permalink_url)
    h.assert_eq[String]("diff", c.diff_url)
    h.assert_eq[String]("patch", c.patch_url)
    h.assert_eq[String]("diverged", c.status)
    h.assert_eq[I64](4, c.ahead_by)
    h.assert_eq[I64](3, c.behind_by)
    h.assert_eq[I64](4, c.total_commits)
    h.assert_eq[String]("cssha_base", c.base_commit.sha)
    h.assert_eq[String]("cssha_merge", c.merge_base_commit.sha)
    h.assert_eq[USize](2, c.commits.results.size())
    h.assert_eq[String]("cssha_one", c.commits.results(0)?.sha)
    h.assert_eq[String]("cssha_two", c.commits.results(1)?.sha)
    h.assert_eq[USize](2, c.files.size())
    h.assert_eq[String]("filename_file", c.files(0)?.filename)
    h.assert_eq[String]("filename_other", c.files(1)?.filename)
    h.assert_true(c.commits.next_page() is None)
    h.assert_true(c.commits.prev_page() is None)
    let empty = first
      .update("status", "identical")
      .update("ahead_by", I64(0))
      .update("behind_by", I64(0))
      .update("total_commits", I64(0))
      .update("commits", JSONArray)
      .update("files", JSONArray)
    let e = CommitComparisonJSONConverter(JSONNav(empty), "", creds)?
    h.assert_eq[USize](0, e.commits.results.size())
    h.assert_eq[USize](0, e.files.size())

class \nodoc\ _TestComparisonErrors is UnitTest
  fun name(): String => "compare-commits/errors"

  fun ref apply(h: TestHelper) ? =>
    let creds = _TestDummyCredentials(h)
    let obj = _ComparisonFixture.first()
    CommitComparisonJSONConverter(JSONNav(obj), "", creds)?
    for key in obj.keys() do
      try
        CommitComparisonJSONConverter(JSONNav(obj.remove(key)), "", creds)?
        h.fail("Accepted missing " + key)
      end
    end
    let bad_file = _TestCommitFileJSON("x").update("sha", None)
    let bad_commit = _TestCommitSummaryJSON("x").update("commit", None)
    let malformed: Array[JSONObject] val =
      [ obj.update("files", JSONArray.push(bad_file))
        obj.update("commits", JSONArray.push(bad_commit))
        obj.update("base_commit", bad_commit)
        obj.update("merge_base_commit", bad_commit) ]
    for item in malformed.values() do
      try
        CommitComparisonJSONConverter(JSONNav(item), "", creds)?
        h.fail("Accepted malformed nested data")
      end
    end
    let second = _ComparisonFixture.second()
    let page = _ComparisonPage("fixed")
    page(JSONNav(second), "", creds)?
    try
      page(JSONNav(second.update("permalink_url", "moved")), "", creds)?
      h.fail("Accepted a different comparison")
    end

class \nodoc\ _TestComparisonConversionFailure is UnitTest
  fun name(): String => "compare-commits/conversion-failure"

  fun ref apply(h: TestHelper) =>
    h.long_test(2_000_000_000)
    let p = Promise[CommitComparisonOrError]
    p.next[None]({(result: CommitComparisonOrError) =>
      h.assert_true(result is req.ConversionFailed)
      h.complete(true)
    })
    _ComparisonReceiver(p).success(
      JSONNav(_ComparisonFixture.second()), "", _TestDummyCredentials(h))

class \nodoc\ _TestComparisonPrevious is UnitTest
  fun name(): String => "compare-commits/previous-page"

  fun ref apply(h: TestHelper) ? =>
    let page =
      _ComparisonPage("fixed")(
        JSONNav(_ComparisonFixture.second()),
        "</relative>; rel=\"prev\"",
        _TestDummyCredentials(h))?
    h.long_test(2_000_000_000)
    match page.prev_page()
    | let p: Promise[(PaginatedList[CommitSummary] | req.RequestError)] =>
      p.next[None]({(result: (PaginatedList[CommitSummary] | req.RequestError))
      =>
        match result
        | let _: req.InvalidURL => h.complete(true)
        else h.complete(false)
        end
      })
    else h.complete(false)
    end
