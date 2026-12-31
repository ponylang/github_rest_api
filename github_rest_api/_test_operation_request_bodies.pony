use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _OperationRequestBodyTests
  """
  Registers a request-body test for each operation that sends a JSON body,
  covering each optional argument both set and left out.
  """
  fun tests(test: PonyTest) =>
    test(_TestOperationRequestBody[Array[String] val](
      "operation-request-body/set-repository-topics",
      "51922",
      """{"names":["Z\"x","a\nb"]}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryTopicsOrError]
      =>
        SetRepositoryTopics._apply_at(
          base, "a/b", "r x", ["Z\"x"; "a\nb"], creds)
      } val))
    test(_TestOperationRequestBody[Array[String] val](
      "operation-request-body/set-repository-topics-oo",
      "51923",
      """{"names":["Z\"x","a\nb"]}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryTopicsOrError]
      =>
        _SetRepositoryTopicsTests.via_repo(base, creds, ["Z\"x"; "a\nb"])
      } val))
    test(_TestOperationRequestBody[Array[String] val](
      "operation-request-body/set-repository-topics/empty",
      "51924",
      """{"names":[]}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryTopicsOrError]
      =>
        SetRepositoryTopics._apply_at(
          base, "a/b", "r x", recover val Array[String] end, creds)
      } val))
    test(_TestOperationRequestBody[Array[String] val](
      "operation-request-body/set-repository-topics-oo/empty",
      "51925",
      """{"names":[]}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryTopicsOrError]
      =>
        _SetRepositoryTopicsTests.via_repo(
          base, creds, recover val Array[String] end)
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/create-repository-file",
      "51502",
      """{"message":"a\n\"b","content":"+/8="}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        CreateRepositoryFile._apply_at(
          base, "o", "r", "a", "a\n\"b", [0xfb; 0xff], creds)
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/create-repository-file-oo",
      "51503",
      """{"message":"a\n\"b","content":"YWJj","branch":"t/x"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_file("a", "a\n\"b", "abc".array(), "t/x")
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/create-repository-file-oo/default",
      "51504",
      """{"message":"a\n\"b","content":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_file("a", "a\n\"b", [])
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/create-repository-file/branch",
      "51505",
      """{"message":"a\n\"b","content":"aGk=","branch":"t/x"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        CreateRepositoryFile._apply_at(
          base, "o", "r", "a", "a\n\"b", "hi".array(), creds, "t/x")
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/create-repository-file/empty-branch",
      "51506",
      """{"message":"a\n\"b","content":"","branch":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        CreateRepositoryFile._apply_at(
          base, "o", "r", "a", "a\n\"b", [], creds, "")
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/create-repository-file-oo/empty-fields",
      "51507",
      """{"message":"","content":"YWJj","branch":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_file("a", "", "abc".array(), "")
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/update-repository-file",
      "51402",
      """{"sha":"old","message":"a\n\"b","content":"+/8="}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        UpdateRepositoryFile._apply_at(
          base, "o", "r", "a", "old", "a\n\"b", [0xfb; 0xff], creds)
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/update-repository-file-oo",
      "51403",
      """{"sha":"old","message":"a\n\"b","content":"YWJj","branch":"t/x"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.update_file("a", "old", "a\n\"b", "abc".array(), "t/x")
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/update-repository-file-oo/default",
      "51404",
      """{"sha":"old","message":"a\n\"b","content":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.update_file("a", "old", "a\n\"b", [])
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/update-repository-file/branch",
      "51405",
      """{"sha":"old","message":"a\n\"b","content":"aGk=","branch":"t/x"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        UpdateRepositoryFile._apply_at(
          base, "o", "r", "a", "old", "a\n\"b", "hi".array(), creds, "t/x")
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/update-repository-file/empty-branch",
      "51406",
      """{"sha":"old","message":"a\n\"b","content":"","branch":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        UpdateRepositoryFile._apply_at(
          base, "o", "r", "a", "old", "a\n\"b", [], creds, "")
      } val))
    test(_TestOperationRequestBody[RepositoryFileUpdate](
      "operation-request-body/update-repository-file-oo/empty-fields",
      "51407",
      """{"sha":"","message":"","content":"YWJj","branch":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.update_file("a", "", "", "abc".array(), "")
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileDeletion](
      "operation-request-body/delete-repository-file",
      "51602",
      """{"sha":"old","message":"a\n\"b"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        DeleteRepositoryFile._apply_at(
          base, "o", "r", "a", "old", "a\n\"b", creds)
      } val))
    test(_TestOperationRequestBody[RepositoryFileDeletion](
      "operation-request-body/delete-repository-file-oo",
      "51603",
      """{"sha":"old","message":"a\n\"b","branch":"t/x"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.delete_file("a", "old", "a\n\"b", "t/x")
        else
          Promise[RepositoryFileDeletionOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileDeletion](
      "operation-request-body/delete-repository-file-oo/default",
      "51604",
      """{"sha":"old","message":"a\n\"b"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.delete_file("a", "old", "a\n\"b")
        else
          Promise[RepositoryFileDeletionOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[RepositoryFileDeletion](
      "operation-request-body/delete-repository-file/branch",
      "51605",
      """{"sha":"old","message":"a\n\"b","branch":"t/x"}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        DeleteRepositoryFile._apply_at(
          base, "o", "r", "a", "old", "a\n\"b", creds, "t/x")
      } val))
    test(_TestOperationRequestBody[RepositoryFileDeletion](
      "operation-request-body/delete-repository-file/empty-branch",
      "51606",
      """{"sha":"old","message":"a\n\"b","branch":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        DeleteRepositoryFile._apply_at(
          base, "o", "r", "a", "old", "a\n\"b", creds, "")
      } val))
    test(_TestOperationRequestBody[RepositoryFileDeletion](
      "operation-request-body/delete-repository-file-oo/empty-fields",
      "51607",
      """{"sha":"","message":"","branch":""}""",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.delete_file("a", "", "", "")
        else
          Promise[RepositoryFileDeletionOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-run",
      "49606",
      """{"enable_debug_logging":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunWorkflowRun._apply_at(base_url, "a/b", "r x", 52053764139, creds)
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-run/debug",
      "49607",
      """{"enable_debug_logging":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunWorkflowRun._apply_at(
          base_url, "a/b", "r x", 52053764139, creds, true)
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-run-oo",
      "49608",
      """{"enable_debug_logging":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.rerun()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-run-oo/debug",
      "49609",
      """{"enable_debug_logging":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.rerun(true)
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-job",
      "50702",
      """{"enable_debug_logging":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunWorkflowJob._apply_at(base_url, "a/b", "r x", 161392440359, creds)
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-job/debug",
      "50703",
      """{"enable_debug_logging":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunWorkflowJob._apply_at(
          base_url, "a/b", "r x", 161392440359, creds, true)
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-job-oo",
      "50704",
      """{"enable_debug_logging":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.rerun_workflow_job(161392440360)
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-workflow-job-oo/debug",
      "50705",
      """{"enable_debug_logging":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.rerun_workflow_job(161392440360, true)
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-failed-workflow-jobs",
      "49610",
      """{"enable_debug_logging":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunFailedWorkflowJobs._apply_at(
          base_url, "a/b", "r x", 52053764139, creds)
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-failed-workflow-jobs/debug",
      "49611",
      """{"enable_debug_logging":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunFailedWorkflowJobs._apply_at(
          base_url, "a/b", "r x", 52053764139, creds, true)
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-failed-workflow-jobs-oo",
      "49612",
      """{"enable_debug_logging":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.rerun_failed_jobs()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowRunRequestAccepted](
      "operation-request-body/rerun-failed-workflow-jobs-oo/debug",
      "49613",
      """{"enable_debug_logging":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.rerun_failed_jobs(true)
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status",
      "48932",
      """{"state":"pending"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        CreateCommitStatus._apply_at(
          base_url, "a/b", "r x", "c/d", StatePending, creds)
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status/all",
      "48933",
      """{"state":"success","context":"build",""" +
        """"description":"ok \"✓\"","target_url":"link"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        CreateCommitStatus._apply_at(
          base_url,
          "a/b",
          "r x",
          "c/d",
          StateSuccess,
          creds,
          "build",
          "ok \"✓\"",
          "link")
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status-oo",
      "48934",
      """{"state":"failure","context":"test",""" +
        """"description":"failed","target_url":"url"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        try
          let repo = _CreateStatusTests.repo(base_url + "/mock/{sha}", creds)?
          repo.create_commit_status(
            "c/d", StateFailure, "test", "failed", "url")
        else
          Promise[CommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status-oo/defaults",
      "48935",
      """{"state":"error"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        try
          let repo = _CreateStatusTests.repo(base_url + "/mock/{sha}", creds)?
          repo.create_commit_status("c/d", StateError)
        else
          Promise[CommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status/empty",
      "48936",
      """{"state":"failure","context":"",""" +
        """"description":"","target_url":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        CreateCommitStatus._apply_at(
          base_url, "a/b", "r x", "c/d", StateFailure, creds, "", "", "")
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status/context",
      "48941",
      """{"state":"success","context":"ci/build"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        CreateCommitStatus._apply_at(
          base_url,
          "o",
          "r",
          "abc",
          StateSuccess,
          creds where context = "ci/build")
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status/description",
      "48942",
      """{"state":"success","description":"passed"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        CreateCommitStatus._apply_at(
          base_url,
          "o",
          "r",
          "abc",
          StateSuccess,
          creds where description = "passed")
      } val))
    test(_TestOperationRequestBody[CommitStatus](
      "operation-request-body/create-commit-status/target-url",
      "48943",
      """{"state":"success","target_url":"https://example.com/build"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        CreateCommitStatus._apply_at(
          base_url,
          "o",
          "r",
          "abc",
          StateSuccess,
          creds where target_url = "https://example.com/build")
      } val))
    test(_TestOperationRequestBody[req.Deleted](
      "operation-request-body/create-repository-dispatch",
      "48882",
      """{"event_type":"build"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        CreateRepositoryDispatch._apply_at(
          base_url, "a/b", "r x", "build", creds)
      } val))
    test(_TestOperationRequestBody[req.Deleted](
      "operation-request-body/create-repository-dispatch-oo",
      "48883",
      """{"event_type":"build","client_payload":{"v":"1"}}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.create_dispatch("build", [("v", "1")])
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[req.Deleted](
      "operation-request-body/create-repository-dispatch-oo-defaults",
      "48898",
      """{"event_type":"publish"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.create_dispatch("publish")
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[req.Deleted](
      "operation-request-body/create-repository-dispatch/empty",
      "48884",
      """{"event_type":"build","client_payload":{}}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        CreateRepositoryDispatch._apply_at(
          base_url,
          "a/b",
          "r x",
          "build",
          creds,
          recover val Array[(String, JSONValue)] end)
      } val))
    test(_TestOperationRequestBody[req.Deleted](
      "operation-request-body/create-repository-dispatch/nested",
      "48885",
      """
      {"event_type":"b\"âtir","client_payload":{
        "data":{"name":"a\"b"},"list":[true,7,null],"size":1.25,"x":null}}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        CreateRepositoryDispatch._apply_at(
          base_url,
          "a/b",
          "r x",
          "b\"âtir",
          creds,
          [ ("data", JSONObject.update("name", "a\"b"))
            ("list", JSONArray.push(true).push(I64(7)).push(None))
            ("size", F64(1.25))
            ("x", None) ])
      } val))
    test(_TestOperationRequestBody[req.Deleted](
      "operation-request-body/create-repository-dispatch/duplicates",
      "48886",
      """{"event_type":"build","client_payload":{"x":true}}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        CreateRepositoryDispatch._apply_at(
          base_url,
          "a/b",
          "r x",
          "build",
          creds,
          [("x", "old"); ("x", true)])
      } val))
    test(_TestOperationRequestBody[WorkflowDispatch](
      "operation-request-body/dispatch-workflow",
      "48782",
      """{"ref":"main"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowDispatchOrError]
      =>
        DispatchWorkflow._apply_at(
          base_url, "a/b", "x y", "build.yml", "main", creds)
      } val))
    test(_TestOperationRequestBody[WorkflowDispatch](
      "operation-request-body/dispatch-workflow-oo",
      "48783",
      """{"ref":"dev/x","inputs":{"fast":false,"count":17,"name":"a\"b"}}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowDispatchOrError]
      =>
        try
          _WorkflowDispatchTests.repo(base_url, creds)?.dispatch_workflow(
            "build.yml",
            "dev/x",
            [("fast", false); ("count", I64(17)); ("name", "a\"b")])
        else
          Promise[WorkflowDispatchOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowDispatch](
      "operation-request-body/dispatch-workflow-oo-defaults",
      "48790",
      """{"ref":"main"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowDispatchOrError]
      =>
        try
          _WorkflowDispatchTests.repo(base_url, creds)?.dispatch_workflow(
            "build.yml", "main")
        else
          Promise[WorkflowDispatchOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[WorkflowDispatch](
      "operation-request-body/dispatch-workflow-empty",
      "48784",
      """{"ref":"tag","inputs":{}}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowDispatchOrError]
      =>
        DispatchWorkflow._apply_at(
          base_url,
          "a/b",
          "x y",
          "build.yml",
          "tag",
          creds,
          recover val Array[(String, (String | Bool | I64))] end)
      } val))
    test(_TestOperationRequestBody[WorkflowDispatch](
      "operation-request-body/dispatch-workflow-duplicates",
      "48785",
      """{"ref":"dev","inputs":{"x":true}}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowDispatchOrError]
      =>
        DispatchWorkflow._apply_at(
          base_url,
          "a/b",
          "x y",
          "build.yml",
          "dev",
          creds,
          [("x", "a"); ("x", true)])
      } val))
    test(_TestOperationRequestBody[Gist](
      "operation-request-body/create-gist",
      "48246",
      """
      {"files":{"a.txt":{"content":"A"},"b.txt":{"content":"B"}},
       "public":true,"description":"d"}
      """,
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        CreateGist._apply_at(
          base_url,
          [("a.txt", "A"); ("b.txt", "B")],
          creds
          where description = "d", is_public = true)
      } val))
    test(_TestOperationRequestBody[Gist](
      "operation-request-body/create-gist-defaults",
      "48247",
      """{"files":{"a.txt":{"content":"A"}},"public":false}""",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        CreateGist._apply_at(base_url, [("a.txt", "A")], creds)
      } val))
    test(_TestOperationRequestBody[Gist](
      "operation-request-body/update-gist",
      "48248",
      """
      {"files":{
         "edit.txt":{"content":"E"},
         "old.txt":{"filename":"new.txt","content":"R"},
         "move.txt":{"filename":"moved.txt"},
         "gone.txt":null},
       "description":"d"}
      """,
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        UpdateGist._apply_at(
          base_url,
          "g",
          [ ("edit.txt", GistFileEdit("E"))
            ("old.txt", GistFileRename("new.txt", "R"))
            ("move.txt", GistFileRename("moved.txt"))
            ("gone.txt", GistFileDelete) ],
          creds
          where description = "d")
      } val))
    test(_TestOperationRequestBody[Gist](
      "operation-request-body/update-gist-defaults",
      "48249",
      """{"files":{"edit.txt":{"content":"E"}}}""",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        UpdateGist._apply_at(
          base_url, "g", [("edit.txt", GistFileEdit("E"))], creds)
      } val))
    test(_TestOperationRequestBody[GistComment](
      "operation-request-body/create-gist-comment",
      "48250",
      """{"body":"hello"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        CreateGistComment._apply_at(base_url, "g", "hello", creds)
      } val))
    test(_TestOperationRequestBody[GistComment](
      "operation-request-body/update-gist-comment",
      "48251",
      """{"body":"edited"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        UpdateGistComment._apply_at(base_url, "g", 5, "edited", creds)
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag",
      "50101",
      """{"tag":"v\"1","message":"msg\nline","object":"id","type":"commit"}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at(
          base, "a/b", "r x", "v\"1", "msg\nline", "id", creds)
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag/tree",
      "50102",
      """{"tag":"v\"1","message":"msg\nline","object":"id",""" +
        """"type":"tree","tagger":{"name":"a\"b","email":"a@example.com"}}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at(
          base,
          "a/b",
          "r x",
          "v\"1",
          "msg\nline",
          "id",
          creds,
          TagTree,
          GitTagger("a\"b", "a@example.com"))
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag/blob",
      "50103",
      """{"tag":"v\"1","message":"msg\nline","object":"id","type":"blob",""" +
        """"tagger":{"name":"n","email":"e","date":"2026-01-01T00:00:00Z"}}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at(
          base,
          "a/b",
          "r x",
          "v\"1",
          "msg\nline",
          "id",
          creds,
          TagBlob,
          GitTagger("n", "e", "2026-01-01T00:00:00Z"))
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag/empty",
      "50104",
      """{"tag":"","message":"","object":"",""" +
        """"type":"commit","tagger":{"name":"","email":"","date":""}}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at(
          base,
          "a/b",
          "r x",
          "",
          "",
          "",
          creds,
          TagCommit,
          GitTagger("", "", ""))
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag-oo",
      "50106",
      """{"tag":"v\"1","message":"msg\nline","object":"id","type":"commit"}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_tag("v\"1", "msg\nline", "id")
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag-oo/tree",
      "50107",
      """{"tag":"v\"1","message":"msg\nline","object":"id",""" +
        """"type":"tree","tagger":{"name":"a\"b","email":"a@example.com"}}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_tag(
            "v\"1",
            "msg\nline",
            "id",
            TagTree,
            GitTagger("a\"b", "a@example.com"))
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag-oo/blob",
      "50108",
      """{"tag":"v\"1","message":"msg\nline","object":"id","type":"blob",""" +
        """"tagger":{"name":"n","email":"e","date":"2026-01-01T00:00:00Z"}}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_tag(
            "v\"1",
            "msg\nline",
            "id",
            TagBlob,
            GitTagger("n", "e", "2026-01-01T00:00:00Z"))
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[GitTag](
      "operation-request-body/create-git-tag-oo/empty",
      "50109",
      """{"tag":"","message":"","object":"",""" +
        """"type":"commit","tagger":{"name":"","email":"","date":""}}""",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_tag("", "", "", TagCommit, GitTagger("", "", ""))
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[GitReference](
      "operation-request-body/create-git-reference",
      "49401",
      """{"ref":"refs/heads/a\"b","sha":"id\nx"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        CreateGitReference._apply_at(
          base_url, "a/b", "r x", "heads/a\"b", "id\nx", creds)
      } val))
    test(_TestOperationRequestBody[GitReference](
      "operation-request-body/create-git-reference/prefix",
      "49423",
      """{"ref":"refs/refs/heads/topic","sha":"id"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        CreateGitReference._apply_at(
          base_url, "o", "r", "refs/heads/topic", "id", creds)
      } val))
    test(_TestOperationRequestBody[GitReference](
      "operation-request-body/create-git-reference-oo",
      "49403",
      """{"ref":"refs/heads/a\"b","sha":"id\nx"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.create_git_reference("heads/a\"b", "id\nx")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[GitReference](
      "operation-request-body/update-git-reference",
      "49405",
      """{"sha":"id\nx","force":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        UpdateGitReference._apply_at(
          base_url, "a/b", "r x", "heads/a\"b", "id\nx", creds)
      } val))
    test(_TestOperationRequestBody[GitReference](
      "operation-request-body/update-git-reference/force",
      "49406",
      """{"sha":"id\nx","force":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        UpdateGitReference._apply_at(
          base_url, "a/b", "r x", "heads/a\"b", "id\nx", creds
          where force = true)
      } val))
    test(_TestOperationRequestBody[GitReference](
      "operation-request-body/update-git-reference-oo",
      "49408",
      """{"sha":"id\nx","force":false}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.update_git_reference("heads/a\"b", "id\nx")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[GitReference](
      "operation-request-body/update-git-reference-oo/force",
      "49409",
      """{"sha":"id\nx","force":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.update_git_reference("heads/a\"b", "id\nx" where force = true)
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/create-issue",
      "48311",
      "{\"title\":\"a \\\"title\\\"\"," +
        "\"body\":\"a\\nb\"," +
        "\"labels\":[\"a,b\",\"c\"]," +
        "\"assignees\":[\"x\",\"y\"]," +
        "\"type\":\"Task\"," +
        "\"milestone\":3}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        CreateIssue._apply_at(
          base_url, "o", "r", "a \"title\"", creds where
          body = "a\nb",
          labels = ["a,b"; "c"],
          assignees = ["x"; "y"],
          issue_type = "Task",
          milestone = 3)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/create-issue/title",
      "48312",
      "{\"title\":\"only\"}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        CreateIssue._apply_at(base_url, "o", "r", "only", creds)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue",
      "48313",
      "{\"title\":\"a \\\"title\\\"\"," +
        "\"body\":\"a\\nb\"," +
        "\"labels\":[\"a,b\",\"c\"]," +
        "\"assignees\":[\"x\",\"y\"]," +
        "\"type\":\"Task\"," +
        "\"milestone\":3," +
        "\"state\":\"closed\"}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(
          base_url, "o", "r", 42, creds where
          title = "a \"title\"",
          body = "a\nb",
          labels = ["a,b"; "c"],
          assignees = ["x"; "y"],
          issue_type = "Task",
          milestone = 3,
          state = StateClosed)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/empty",
      "48314",
      "{}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/title",
      "48315",
      "{\"title\":\"new\"}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(base_url, "o", "r", 42, creds where title = "new")
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/body",
      "48316",
      "{\"body\":\"\"}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(base_url, "o", "r", 42, creds where body = "")
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/state",
      "48317",
      "{\"state\":\"open\"}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(
          base_url, "o", "r", 42, creds where
          state = StateOpen)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/labels",
      "48318",
      "{\"labels\":[]}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(
          base_url, "o", "r", 42, creds where
          labels = recover val Array[String] end)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/assignees",
      "48319",
      "{\"assignees\":[]}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(
          base_url, "o", "r", 42, creds where
          assignees = recover val Array[String] end)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/type",
      "48320",
      "{\"type\":\"Bug\"}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(
          base_url, "o", "r", 42, creds where
          issue_type = "Bug")
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/milestone",
      "48321",
      "{\"milestone\":1}",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(base_url, "o", "r", 42, creds where milestone = 1)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/update-issue/close-oo",
      "48323",
      """{"state":"closed"}""",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          let data = _IssueWriteResponse.json(base_url, "open")
          let issue = IssueJSONConverter(JSONNav(data), creds)?
          issue.update(where new_state = StateClosed)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/create-pull-request",
      "48326",
      """{"title":"new","head":"u:fix","base":"main"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        CreatePullRequest._apply_at(
          base_url, "o", "r", "new", "u:fix", "main", creds)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/create-pull-request/all",
      "48327",
      """
      {"title":"new",
       "head":"u:fix",
       "base":"main",
       "body":"say \"hi\"\nagain",
       "draft":false,
       "maintainer_can_modify":true,
       "head_repo":"u/fork"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        CreatePullRequest._apply_at(
          base_url, "o", "r", "new", "u:fix", "main", creds where
          body = "say \"hi\"\nagain",
          draft = false,
          maintainer_can_modify = true,
          head_repo = "u/fork")
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/create-pull-request/body",
      "48339",
      """{"title":"new","head":"u:fix","base":"main","body":"text"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        CreatePullRequest._apply_at(
          base_url, "o", "r", "new", "u:fix", "main", creds where
          body = "text")
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/create-pull-request/head_repo",
      "48340",
      """{"title":"new","head":"u:fix","base":"main","head_repo":"u/fork"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        CreatePullRequest._apply_at(
          base_url, "o", "r", "new", "u:fix", "main", creds where
          head_repo = "u/fork")
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/create-pull-request/draft",
      "48328",
      """{"title":"new","head":"u:fix","base":"main","draft":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        CreatePullRequest._apply_at(
          base_url, "o", "r", "new", "u:fix", "main", creds where
          draft = true)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/create-pull-request/maintainer",
      "48329",
      """
      {"title":"new",
       "head":"u:fix",
       "base":"main",
       "maintainer_can_modify":false}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        CreatePullRequest._apply_at(
          base_url, "o", "r", "new", "u:fix", "main", creds where
          maintainer_can_modify = false)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request",
      "48330",
      """
      {"title":"updated",
       "body":"text",
       "state":"closed",
       "base":"next",
       "maintainer_can_modify":false}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(
          base_url, "o", "r", 42, creds where
          title = "updated",
          body = "text",
          state = StateClosed,
          base = "next",
          maintainer_can_modify = false)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request/empty",
      "48331",
      """{}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request/title",
      "48332",
      """{"title":"new"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(
          base_url, "o", "r", 42, creds where
          title = "new")
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request/body",
      "48333",
      """{"body":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(
          base_url, "o", "r", 42, creds where
          body = "")
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request/state",
      "48334",
      """{"state":"open"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(
          base_url, "o", "r", 42, creds where
          state = StateOpen)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request/base",
      "48335",
      """{"base":"main"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(
          base_url, "o", "r", 42, creds where
          base = "main")
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request/maintainer_can_modify",
      "48336",
      """{"maintainer_can_modify":true}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(
          base_url, "o", "r", 42, creds where
          maintainer_can_modify = true)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/update-pull-request/close-oo",
      "48337",
      """{"state":"closed"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          let data = _TestPullRequestJSON("x").update("url", base_url + "/42")
          let pr = PullRequestJSONConverter(JSONNav(data), creds)?
          pr.update(where new_state = StateClosed)
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[IssueComment](
      "operation-request-body/update-issue-comment",
      "48295",
      """{"body":"say \"hi\"\nagain"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueCommentOrError]
      =>
        UpdateIssueComment._apply_at(
          base_url,
          "o",
          "r",
          83,
          "say \"hi\"\nagain",
          creds)
      } val))
    test(_TestOperationRequestBody[IssueComment](
      "operation-request-body/create-issue-comment",
      "48252",
      """{"body":"thanks"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueCommentOrError]
      =>
        CreateIssueComment._apply_at(base_url, "o", "r", 7, "thanks", creds)
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/create-label",
      "48253",
      """{"name":"bug","color":"ff0000","description":"broken"}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        CreateLabel._apply_at(
          base_url,
          "o",
          "r",
          "bug",
          creds
          where color = "ff0000", description = "broken")
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/create-label-defaults",
      "48254",
      """{"name":"bug"}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        CreateLabel._apply_at(base_url, "o", "r", "bug", creds)
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/create-label-description-only",
      "48257",
      """{"name":"bug","description":"broken"}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        CreateLabel._apply_at(
          base_url, "o", "r", "bug", creds where description = "broken")
      } val))
    test(_TestOperationRequestBody[GeneratedReleaseNotes](
      "operation-request-body/generate-release-notes",
      "50402",
      """
      {"tag_name":"v1"}
      """,
      {(base: String, creds: req.Credentials)
        : Promise[GeneratedReleaseNotesOrError]
      =>
        GenerateReleaseNotes._apply_at(base, "o", "r", "v1", creds)
      } val))
    test(_TestOperationRequestBody[GeneratedReleaseNotes](
      "operation-request-body/generate-release-notes-oo/all",
      "50403",
      """
      {"tag_name":"v2","target_commitish":"release/2",
       "previous_tag_name":"v1","configuration_file_path":"a\"b.yml"}
      """,
      {(base: String, creds: req.Credentials)
        : Promise[GeneratedReleaseNotesOrError]
      =>
        try
          let repo = _ReleaseTestRepository(base, creds)?
          repo.generate_release_notes("v2", "release/2", "v1", "a\"b.yml")
        else
          Promise[GeneratedReleaseNotesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[GeneratedReleaseNotes](
      "operation-request-body/generate-release-notes/target-commitish",
      "50404",
      """
      {"tag_name":"v1","target_commitish":"main"}
      """,
      {(base: String, creds: req.Credentials)
        : Promise[GeneratedReleaseNotesOrError]
      =>
        GenerateReleaseNotes._apply_at(
          base, "o", "r", "v1", creds
          where target_commitish = "main")
      } val))
    test(_TestOperationRequestBody[GeneratedReleaseNotes](
      "operation-request-body/generate-release-notes/previous-tag-name",
      "50405",
      """
      {"tag_name":"v1","previous_tag_name":""}
      """,
      {(base: String, creds: req.Credentials)
        : Promise[GeneratedReleaseNotesOrError]
      =>
        GenerateReleaseNotes._apply_at(
          base, "o", "r", "v1", creds
          where previous_tag_name = "")
      } val))
    test(_TestOperationRequestBody[GeneratedReleaseNotes](
      "operation-request-body/generate-release-notes/configuration-file-path",
      "50406",
      """
      {"tag_name":"v1","configuration_file_path":"release.yml"}
      """,
      {(base: String, creds: req.Credentials)
        : Promise[GeneratedReleaseNotesOrError]
      =>
        GenerateReleaseNotes._apply_at(
          base, "o", "r", "v1", creds
          where configuration_file_path = "release.yml")
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/create-release",
      "48255",
      """
      {"tag_name":"v1","name":"n","body":"b","target_commitish":"main",
       "draft":true,"prerelease":false}
      """,
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        CreateRelease._apply_at(
          base_url,
          "o",
          "r",
          "v1",
          "n",
          "b",
          creds
          where target_commitish = "main", draft = true, prerelease = false)
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/create-release-prerelease",
      "48256",
      """
      {"tag_name":"v1","name":"n","body":"b","draft":false,"prerelease":true}
      """,
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        CreateRelease._apply_at(
          base_url, "o", "r", "v1", "n", "b", creds where prerelease = true)
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release",
      "48343",
      """
      {"tag_name":"v2",
       "name":"Release 2",
       "body":"say \"hi\"\nagain",
       "target_commitish":"main",
       "draft":false,
       "prerelease":true}
      """,
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url,
          "o",
          "r",
          123,
          creds
          where tag_name = "v2",
          name = "Release 2",
          body = "say \"hi\"\nagain",
          target_commitish = "main",
          draft = false,
          prerelease = true)
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/empty",
      "48344",
      """{}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(base_url, "o", "r", 123, creds)
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/tag-name",
      "48345",
      """{"tag_name":"v2"}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url, "o", "r", 123, creds where tag_name = "v2")
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/name",
      "48346",
      """{"name":"Release 2"}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url, "o", "r", 123, creds where name = "Release 2")
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/body",
      "48347",
      """{"body":""}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url, "o", "r", 123, creds where body = "")
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/target-commitish",
      "48348",
      """{"target_commitish":"main"}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url, "o", "r", 123, creds where target_commitish = "main")
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/draft",
      "48349",
      """{"draft":true}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url, "o", "r", 123, creds where draft = true)
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/prerelease",
      "48350",
      """{"prerelease":false}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url, "o", "r", 123, creds where prerelease = false)
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/publish-oo",
      "48351",
      """{"draft":false}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        try
          let data = _TestReleaseJSON("x").update("url", base_url + "/123")
          let release = ReleaseJSONConverter(JSONNav(data), creds)?
          release.update(where new_draft = false)
        else
          Promise[ReleaseOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Release](
      "operation-request-body/update-release/name-oo",
      "48353",
      """{"name":"Release 2"}""",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        try
          let data = _TestReleaseJSON("x").update("url", base_url + "/123")
          let release = ReleaseJSONConverter(JSONNav(data), creds)?
          release.update(where new_name = "Release 2")
        else
          Promise[ReleaseOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Asset](
      "operation-request-body/update-release-asset",
      "48362",
      """{"name":"app.tar.gz","label":"say \"hi\"\nagain"}""",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        UpdateReleaseAsset._apply_at(
          base_url,
          "o",
          "r",
          456,
          creds
          where name = "app.tar.gz",
          label = "say \"hi\"\nagain")
      } val))
    test(_TestOperationRequestBody[Asset](
      "operation-request-body/update-release-asset/empty",
      "48363",
      """{}""",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        UpdateReleaseAsset._apply_at(base_url, "o", "r", 456, creds)
      } val))
    test(_TestOperationRequestBody[Asset](
      "operation-request-body/update-release-asset/name",
      "48364",
      """{"name":""}""",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        UpdateReleaseAsset._apply_at(
          base_url, "o", "r", 456, creds where name = "")
      } val))
    test(_TestOperationRequestBody[Asset](
      "operation-request-body/update-release-asset/label",
      "48365",
      """{"label":""}""",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        UpdateReleaseAsset._apply_at(
          base_url, "o", "r", 456, creds where label = "")
      } val))
    test(_TestOperationRequestBody[Asset](
      "operation-request-body/update-release-asset/name-oo",
      "48366",
      """{"name":"app.tar.gz"}""",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        try
          let data = _TestAssetJSON("x").update("url", base_url + "/456")
          let asset = AssetJSONConverter(JSONNav(data), creds)?
          asset.update(where new_name = "app.tar.gz")
        else
          Promise[AssetOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Asset](
      "operation-request-body/update-release-asset/label-oo",
      "48367",
      """{"label":"Linux binary"}""",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        try
          let data = _TestAssetJSON("x").update("url", base_url + "/456")
          let asset = AssetJSONConverter(JSONNav(data), creds)?
          asset.update(where new_label = "Linux binary")
        else
          Promise[AssetOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label",
      "48381",
      """{"new_name":"defect","color":"00ff00","description":"say \"hi\"\n"}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        UpdateLabel._apply_at(
          base_url,
          "o",
          "r",
          "bug",
          creds
          where new_name = "defect",
          color = "00ff00",
          description = "say \"hi\"\n")
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label/empty",
      "48382",
      """{}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        UpdateLabel._apply_at(base_url, "o", "r", "bug", creds)
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label/new-name",
      "48383",
      """{"new_name":""}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        UpdateLabel._apply_at(
          base_url, "o", "r", "bug", creds where new_name = "")
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label/color",
      "48384",
      """{"color":""}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        UpdateLabel._apply_at(
          base_url, "o", "r", "bug", creds where color = "")
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label/description",
      "48385",
      """{"description":""}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        UpdateLabel._apply_at(
          base_url, "o", "r", "bug", creds where description = "")
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label/name-oo",
      "48386",
      """{"new_name":"triage"}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        try
          let data = _TestLabelJSON("x").update("url", base_url + "/bug")
          let label = LabelJSONConverter(JSONNav(data), creds)?
          label.update(where new_name = "triage")
        else
          Promise[LabelOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label/color-oo",
      "48387",
      """{"color":"ff0000"}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        try
          let data = _TestLabelJSON("x").update("url", base_url + "/bug")
          let label = LabelJSONConverter(JSONNav(data), creds)?
          label.update(where new_color = "ff0000")
        else
          Promise[LabelOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Label](
      "operation-request-body/update-label/description-oo",
      "48388",
      """{"description":"Needs info"}""",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        try
          let data = _TestLabelJSON("x").update("url", base_url + "/bug")
          let label = LabelJSONConverter(JSONNav(data), creds)?
          label.update(where new_description = "Needs info")
        else
          Promise[LabelOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/create-milestone/required-only",
      "48526",
      """{"title":"v1.0"}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        CreateMilestone._apply_at(base_url, "o", "r", "v1.0", creds)
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/create-milestone/all-fields",
      "48527",
      """
      {"title":"v1.0","state":"closed","description":"First release",
       "due_on":"2026-12-31T23:59:59Z"}
      """,
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        CreateMilestone._apply_at(
          base_url,
          "o",
          "r",
          "v1.0",
          creds
          where state = StateClosed,
          description = "First release",
          due_on = "2026-12-31T23:59:59Z")
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/create-milestone/empty-description",
      "48528",
      """{"title":"v1.0","description":""}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        CreateMilestone._apply_at(
          base_url, "o", "r", "v1.0", creds where description = "")
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/create-milestone/escaping",
      "48529",
      """{"title":"say \"v1\"","description":"line1\nline2"}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        CreateMilestone._apply_at(
          base_url,
          "o",
          "r",
          "say \"v1\"",
          creds
          where description = "line1\nline2")
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/create-milestone-oo",
      "48530",
      """
      {"title":"v2.0","state":"open","description":"OO desc",
       "due_on":"2027-01-15T00:00:00Z"}
      """,
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        try
          _MilestoneTestRepository(base_url, creds)?.create_milestone(
            "v2.0"
            where state = StateOpen,
            milestone_description = "OO desc",
            due_on = "2027-01-15T00:00:00Z")
        else
          Promise[MilestoneOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone/empty",
      "48531",
      """{}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        UpdateMilestone._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone/title",
      "48532",
      """{"title":"v2.1"}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        UpdateMilestone._apply_at(
          base_url, "o", "r", 42, creds where title = "v2.1")
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone/state-open",
      "48533",
      """{"state":"open"}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        UpdateMilestone._apply_at(
          base_url, "o", "r", 42, creds where state = StateOpen)
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone/empty-description",
      "48534",
      """{"description":""}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        UpdateMilestone._apply_at(
          base_url, "o", "r", 42, creds where description = "")
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone/due-on",
      "48535",
      """{"due_on":"2027-06-01T12:00:00Z"}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        UpdateMilestone._apply_at(
          base_url,
          "o",
          "r",
          42,
          creds
          where due_on = "2027-06-01T12:00:00Z")
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone/all-fields",
      "48536",
      """
      {"title":"v3.0","state":"closed","description":"Done",
       "due_on":"2027-12-31T23:59:59Z"}
      """,
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        UpdateMilestone._apply_at(
          base_url,
          "o",
          "r",
          42,
          creds
          where title = "v3.0",
          state = StateClosed,
          description = "Done",
          due_on = "2027-12-31T23:59:59Z")
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone-oo",
      "48537",
      """
      {"title":"oo-title","state":"closed","description":"oo-desc",
       "due_on":"2028-02-02T02:02:02Z"}
      """,
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        try
          _MilestoneTestFixture(base_url, creds)?.update(
            where new_title = "oo-title",
            new_state = StateClosed,
            new_description = "oo-desc",
            new_due_on = "2028-02-02T02:02:02Z")
        else
          Promise[MilestoneOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/create-milestone-oo/required-only",
      "48546",
      """{"title":"v2.0"}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        try
          _MilestoneTestRepository(base_url, creds)?.create_milestone("v2.0")
        else
          Promise[MilestoneOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Milestone](
      "operation-request-body/update-milestone-oo/empty",
      "48547",
      """{}""",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        try
          _MilestoneTestFixture(base_url, creds)?.update()
        else
          Promise[MilestoneOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/request-pull-request-reviewers",
      "48748",
      """{"reviewers":["alex","b\"c"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RequestPullRequestReviewers._apply_at(
          base_url, "a/b", "x y", 7, ["alex"; "b\"c"], creds)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/request-pull-request-reviewers-oo",
      "48749",
      """{"reviewers":["alex","b\"c"],"team_reviewers":["core","x\\y"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.request_reviewers(
            ["alex"; "b\"c"], ["core"; "x\\y"])
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/rerequest-pull-request-reviewers",
      "48750",
      """{"reviewers":["alex","b\"c"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RerequestPullRequestReviewers._apply_at(
          base_url, "a/b", "x y", 7, ["alex"; "b\"c"], creds)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/rerequest-pull-request-reviewers-oo",
      "48751",
      """{"reviewers":["alex","b\"c"],"team_reviewers":["core","x\\y"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.rerequest_reviewers(
            ["alex"; "b\"c"], ["core"; "x\\y"])
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/remove-requested-reviewers",
      "48752",
      """{"reviewers":["alex","b\"c"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RemoveRequestedReviewers._apply_at(
          base_url, "a/b", "x y", 7, ["alex"; "b\"c"], creds)
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/remove-requested-reviewers-oo",
      "48753",
      """{"reviewers":["alex","b\"c"],"team_reviewers":["core","x\\y"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?
            .remove_requested_reviewers(["alex"; "b\"c"], ["core"; "x\\y"])
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/request-pull-request-reviewers-teams",
      "48754",
      """{"reviewers":[],"team_reviewers":["docs"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RequestPullRequestReviewers._apply_at(
          base_url,
          "a/b",
          "x y",
          7,
          recover val Array[String] end,
          creds,
          ["docs"])
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/rerequest-pull-request-reviewers-teams",
      "48767",
      """{"reviewers":[],"team_reviewers":["docs"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RerequestPullRequestReviewers._apply_at(
          base_url,
          "a/b",
          "x y",
          7,
          recover val Array[String] end,
          creds,
          ["docs"])
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/rerequest-pull-request-reviewers-oo-empty",
      "48755",
      """{"reviewers":["alex","b\"c"],"team_reviewers":[]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.rerequest_reviewers(
            ["alex"; "b\"c"], recover val Array[String] end)
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequest](
      "operation-request-body/remove-requested-reviewers-teams",
      "48756",
      """{"reviewers":[],"team_reviewers":["docs"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RemoveRequestedReviewers._apply_at(
          base_url,
          "a/b",
          "x y",
          7,
          recover val Array[String] end,
          creds,
          ["docs"])
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/add-issue-assignees",
      "49211",
      """{"assignees":["a\"b","x\ny"]}""",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueAssignees._apply_at(
          base_url, "a/b", "x y", 7, ["a\"b"; "x\ny"], creds)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/add-issue-assignees/empty",
      "49212",
      """{"assignees":[]}""",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueAssignees._apply_at(
          base_url, "a/b", "x y", 7, [], creds)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/remove-issue-assignees",
      "49213",
      """{"assignees":["a\"b","x\ny"]}""",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        RemoveIssueAssignees._apply_at(
          base_url, "a/b", "x y", 7, ["a\"b"; "x\ny"], creds)
      } val))
    test(_TestOperationRequestBody[Issue](
      "operation-request-body/remove-issue-assignees/empty",
      "49214",
      """{"assignees":[]}""",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        RemoveIssueAssignees._apply_at(
          base_url, "a/b", "x y", 7, [], creds)
      } val))
    test(_TestOperationRequestBody[Array[IssueFieldValue] val](
      "operation-request-body/update-issue-field-value",
      "54102",
      """{"issue_field_values":[{"field_id":7000000001,"value":"a\"b\nc"}]}""",
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        UpdateIssueFieldValue._apply_at(
          base, "o", "r", 7, 7000000001, "a\"b\nc", creds)
      } val))
    test(_TestOperationRequestBody[Array[IssueFieldValue] val](
      "operation-request-body/update-issue-field-value-oo",
      "54103",
      """{"issue_field_values":[{"field_id":7000000001,"value":"High"}]}""",
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        try
          _IssueAssigneeTests.issue(base, creds)?
            .update_field_value(7000000001, "High")
        else
          Promise[IssueFieldValuesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Array[IssueFieldValue] val](
      "operation-request-body/update-issue-field-value/integer",
      "54104",
      """
      {"issue_field_values":
        [{"field_id":7000000001,"value":9007199254740993}]}
      """,
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        UpdateIssueFieldValue._apply_at(
          base, "o", "r", 7, 7000000001, I64(9007199254740993), creds)
      } val))
    test(_TestOperationRequestBody[Array[IssueFieldValue] val](
      "operation-request-body/update-issue-field-value/float",
      "54105",
      """{"issue_field_values":[{"field_id":7000000001,"value":1.25}]}""",
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        try
          let value = MakeIssueFieldFloat(1.25) as IssueFieldFloat
          _IssueAssigneeTests.issue(base, creds)?
            .update_field_value(7000000001, value)
        else
          Promise[IssueFieldValuesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Array[IssueFieldValue] val](
      "operation-request-body/update-issue-field-value/choices",
      "54106",
      """
      {"issue_field_values":
        [{"field_id":7000000001,"value":["a\"b","x\ny"]}]}
      """,
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        try
          _IssueAssigneeTests.issue(base, creds)?
            .update_field_value(7000000001, ["a\"b"; "x\ny"])
        else
          Promise[IssueFieldValuesOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Array[IssueFieldValue] val](
      "operation-request-body/update-issue-field-value/empty",
      "54107",
      """{"issue_field_values":[{"field_id":7000000001,"value":[]}]}""",
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        UpdateIssueFieldValue._apply_at(
          base, "o", "r", 7, 7000000001, recover val Array[String] end, creds)
      } val))
    test(_TestOperationRequestBody[Array[Label] val](
      "operation-request-body/add-issue-labels",
      "48716",
      """{"labels":["a\"b","x\ny"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        AddIssueLabels._apply_at(
          base_url, "a/b", "x y", 7, ["a\"b"; "x\ny"], creds)
      } val))
    test(_TestOperationRequestBody[Array[Label] val](
      "operation-request-body/add-issue-labels-oo",
      "48717",
      """{"labels":["a\"b","x\ny"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        try
          _LabelTestIssue(base_url, creds)?.add_labels(["a\"b"; "x\ny"])
        else
          Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Array[Label] val](
      "operation-request-body/set-issue-labels-oo-names",
      "48728",
      """{"labels":["a\"b","x\ny"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        try
          _LabelTestIssue(base_url, creds)?.set_labels(["a\"b"; "x\ny"])
        else
          Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[Array[Label] val](
      "operation-request-body/set-issue-labels",
      "48718",
      """{"labels":["a\"b","x\ny"]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        SetIssueLabels._apply_at(
          base_url, "a/b", "x y", 7, ["a\"b"; "x\ny"], creds)
      } val))
    test(_TestOperationRequestBody[Array[Label] val](
      "operation-request-body/set-issue-labels-oo",
      "48719",
      """{"labels":[]}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        try
          _LabelTestIssue(base_url, creds)?.set_labels(
            recover val Array[String] end)
        else
          Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestBranchUpdate](
      "operation-request-body/update-pull-request-branch",
      "49702",
      "{}",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        UpdatePullRequestBranch._apply_at(base_url, "a/b", "r x", 306, creds)
      } val))
    test(_TestOperationRequestBody[PullRequestBranchUpdate](
      "operation-request-body/update-pull-request-branch/sha",
      "49703",
      """{"expected_head_sha":"a\"b\nc"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        UpdatePullRequestBranch._apply_at(
          base_url, "a/b", "r x", 306, creds, "a\"b\nc")
      } val))
    test(_TestOperationRequestBody[PullRequestBranchUpdate](
      "operation-request-body/update-pull-request-branch/empty",
      "49704",
      """{"expected_head_sha":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        UpdatePullRequestBranch._apply_at(
          base_url, "a/b", "r x", 306, creds, "")
      } val))
    test(_TestOperationRequestBody[PullRequestBranchUpdate](
      "operation-request-body/update-pull-request-branch-oo",
      "49705",
      "{}",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        try
          let pr = _BranchUpdateTests.pr(base_url + "/mock", creds)?
          pr.update_branch()
        else
          Promise[PullRequestBranchUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestBranchUpdate](
      "operation-request-body/update-pull-request-branch-oo/sha",
      "49706",
      """{"expected_head_sha":"a\"b\nc"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        try
          let pr = _BranchUpdateTests.pr(base_url + "/mock", creds)?
          pr.update_branch("a\"b\nc")
        else
          Promise[PullRequestBranchUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestBranchUpdate](
      "operation-request-body/update-pull-request-branch-oo/empty",
      "49707",
      """{"expected_head_sha":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        try
          let pr = _BranchUpdateTests.pr(base_url + "/mock", creds)?
          pr.update_branch("")
        else
          Promise[PullRequestBranchUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request",
      "48692",
      """{}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        MergePullRequest._apply_at(base_url, "a/b", "x y", 42, creds)
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request-oo",
      "48693",
      """{}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        try
          _PRMergeTestFixture.pr(base_url, 42, creds)?.merge()
        else
          Promise[PullRequestMergeResultOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request-sha",
      "48698",
      """{"sha":"abc"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        MergePullRequest._apply_at(base_url, "a/b", "x y", 42, creds, "abc")
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request-oo-sha",
      "48699",
      """{"sha":"abc"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        try
          _PRMergeTestFixture.pr(base_url, 42, creds)?.merge("abc")
        else
          Promise[PullRequestMergeResultOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request-squash",
      "48694",
      """
      {"sha":"abc","merge_method":"squash",
        "commit_title":"say \"hi\"","commit_message":"a\nb"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        MergePullRequest._apply_at(
          base_url,
          "a/b",
          "x y",
          42,
          creds,
          "abc",
          SquashMerge,
          "say \"hi\"",
          "a\nb")
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request-oo-commit",
      "48695",
      """
      {"sha":"def","merge_method":"merge",
        "commit_title":"title","commit_message":"more"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        try
          _PRMergeTestFixture.pr(base_url, 42, creds)?.merge(
            "def", MergeCommit, "title", "more")
        else
          Promise[PullRequestMergeResultOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request-rebase",
      "48696",
      """{"merge_method":"rebase"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        MergePullRequest._apply_at(
          base_url, "a/b", "x y", 42, creds where merge_method = RebaseMerge)
      } val))
    test(_TestOperationRequestBody[PullRequestMergeResult](
      "operation-request-body/merge-pull-request-oo-empty",
      "48697",
      """{"commit_message":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        try
          _PRMergeTestFixture.pr(base_url, 42, creds)?.merge(
            where commit_message = "")
        else
          Promise[PullRequestMergeResultOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/create-pull-request-review-oo-default",
      "48687",
      """{"event":"APPROVE"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.create_review(
            ApproveReview)
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/create-pull-request-review-sha",
      "48686",
      """{"event":"APPROVE","commit_id":"abc"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        CreatePullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, ApproveReview, creds, "abc")
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/create-pull-request-review",
      "48674",
      """{"event":"APPROVE"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        CreatePullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, ApproveReview, creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/create-pull-request-review-oo",
      "48675",
      """
      {"event":"REQUEST_CHANGES","body":"fix \"x\"\nnext","commit_id":"abc"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.create_review(
            RequestReviewChanges("fix \"x\"\nnext"), "abc")
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/submit-pull-request-review",
      "48676",
      """{"event":"COMMENT","body":"text"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        SubmitPullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, CommentOnReview("text"), creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/submit-pull-request-review-oo",
      "48677",
      """{"event":"APPROVE","body":"thanks"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.submit(
            ApproveReview("thanks"))
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/update-pull-request-review",
      "51002",
      """{"body":"a\n\"b\""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        UpdatePullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, "a\n\"b\"", creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/update-pull-request-review-oo",
      "51003",
      """{"body":"thanks"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.update("thanks")
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/update-pull-request-review-empty",
      "51004",
      """{"body":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        UpdatePullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, "", creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/dismiss-pull-request-review",
      "51302",
      """{"event":"DISMISS","message":"a\n\"b\""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        DismissPullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, "a\n\"b\"", creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/dismiss-pull-request-review-oo",
      "51303",
      """{"event":"DISMISS","message":"thanks"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.dismiss("thanks")
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/dismiss-pull-request-review-empty",
      "51304",
      """{"event":"DISMISS","message":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        DismissPullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, "", creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/create-pull-request-review-empty",
      "48678",
      """{"event":"APPROVE","body":""}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        CreatePullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, ApproveReview(""), creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReview](
      "operation-request-body/submit-pull-request-review-oo-changes",
      "48679",
      """{"event":"REQUEST_CHANGES","body":"fix"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.submit(
            RequestReviewChanges("fix"))
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment/line-default",
      "48608",
      """
      {"body":"Needs check","commit_id":"abc123","path":"src/a.pony",
       "line":42,"side":"RIGHT"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewComment._apply_at(
          base_url,
          "o",
          "r",
          7,
          "Needs check",
          "abc123",
          "src/a.pony",
          LineComment(42),
          creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment/line-left-escaping",
      "48609",
      """
      {"body":"say \"hi\"\nline2","commit_id":"abc123",
       "path":"src/\"q\".pony","line":10,"side":"LEFT"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewComment._apply_at(
          base_url,
          "o",
          "r",
          7,
          "say \"hi\"\nline2",
          "abc123",
          "src/\"q\".pony",
          LineComment(10, DiffSideLeft),
          creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment/multiline-start-side",
      "48610",
      """
      {"body":"Simplify","commit_id":"abc123","path":"src/a.pony",
       "start_line":10,"line":20,"side":"RIGHT","start_side":"LEFT"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewComment._apply_at(
          base_url,
          "o",
          "r",
          7,
          "Simplify",
          "abc123",
          "src/a.pony",
          MultiLineComment(10, 20, DiffSideRight, DiffSideLeft),
          creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment/multiline-default",
      "48611",
      """
      {"body":"Simplify","commit_id":"abc123","path":"src/a.pony",
       "start_line":10,"line":20,"side":"LEFT","start_side":"LEFT"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewComment._apply_at(
          base_url,
          "o",
          "r",
          7,
          "Simplify",
          "abc123",
          "src/a.pony",
          MultiLineComment(10, 20, DiffSideLeft),
          creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment/file",
      "48612",
      """
      {"body":"Add docstring","commit_id":"abc123","path":"src/a.pony",
       "subject_type":"file"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewComment._apply_at(
          base_url,
          "o",
          "r",
          7,
          "Add docstring",
          "abc123",
          "src/a.pony",
          FileComment,
          creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment-oo",
      "48613",
      """
      {"body":"OO comment","commit_id":"def456","path":"src/b.pony",
       "line":15,"side":"RIGHT"}
      """,
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?
            .create_review_comment(
              "OO comment", "def456", "src/b.pony", LineComment(15))
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment-reply",
      "48614",
      """{"body":"Fixed in next commit"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewCommentReply._apply_at(
          base_url, "o", "r", 7, 301, "Fixed in next commit", creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/create-pr-review-comment-reply-oo",
      "48615",
      """{"body":"OO reply"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        try
          _ReviewCommentTestFixture.comment(base_url, creds)?.reply("OO reply")
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/update-pr-review-comment",
      "48616",
      """{"body":"Updated text"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        UpdatePullRequestReviewComment._apply_at(
          base_url, "o", "r", 301, "Updated text", creds)
      } val))
    test(_TestOperationRequestBody[PullRequestReviewComment](
      "operation-request-body/update-pr-review-comment-oo",
      "48617",
      """{"body":"OO updated"}""",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        try
          _ReviewCommentTestFixture.comment(base_url, creds)?
            .update("OO updated")
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.ConversionFailed)
        end
      } val))

class \nodoc\ iso _TestOperationRequestBody[A: Any val] is UnitTest
  """
  Calls an operation against `_TestRequestBodyResponder` and passes when the
  JSON body the operation sent equals `expected_body`, compared as JSON
  values so key order and whitespace do not matter.
  """
  let _name: String
  let _port: String
  let _expected_body: String
  let _call: {(String, req.Credentials): Promise[(A | req.RequestError)]} val

  new iso create(
    name': String,
    port: String,
    expected_body: String,
    call: {(String, req.Credentials): Promise[(A | req.RequestError)]} val)
  =>
    _name = name'
    _port = port
    _expected_body = expected_body
    _call = call

  fun name(): String =>
    _name

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let creds =
      req.Credentials(TCPConnectAuth(h.env.root) where ssl_ctx' = sslctx)
    let base_url = _TestURL(_TestHost(), _port, "")
    let expected = _TestCanonicalJSON(h, _expected_body, "expected body")?
    let call = _call

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        _TestRequestBodyResponder(),
        {()(h, creds, base_url, expected, call) =>
          call(base_url, creds).next[None](
            {(result: (A | req.RequestError)) =>
              match \exhaustive\ result
              | let e: req.UnexpectedStatus if e.status() == 418 =>
                try
                  let sent =
                    _TestCanonicalJSON(h, e.response_body(), "sent body")?
                  h.assert_eq[String](expected, sent)
                  h.complete(true)
                else
                  h.complete(false)
                end
              | let e: req.RequestError =>
                h.fail("expected a 418 echo, got: " + e.message())
                h.complete(false)
              | let _: A =>
                h.fail("the operation succeeded against a 418 response")
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)

primitive \nodoc\ _TestCanonicalJSON
  """
  Parses `text` as a JSON object and prints it back. Two objects with the same
  keys and values print the same whatever order the keys were added in,
  because `JSONObject` keeps its keys in a persistent hash map that orders
  them by hash, not by insertion; only keys whose hashes collide in full
  could print in a different order. When `text` is not a JSON object, fails
  the test with `what` in the message and raises.
  """
  fun apply(h: TestHelper, text: String, what: String): String ? =>
    match \exhaustive\ JSONParser.parse(text)
    | let o: JSONObject => o.print()
    | let _: JSONParseError =>
      h.fail(what + " is not JSON: " + text)
      error
    | let _: JSONValue =>
      h.fail(what + " is not a JSON object: " + text)
      error
    end
