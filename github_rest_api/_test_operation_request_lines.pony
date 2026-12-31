use ct = "constrained_types"
use "json"
use "net"
use "pony_test"
use "promises"
use req = "request"
use ut = "uri/template"

primitive \nodoc\ _OperationRequestLineTests
  """
  Checks the request line for each operation, the default host for issue
  comments, user authentication, and follower pagination.
  """
  fun tests(test: PonyTest) =>
    test(_TestIssueCommentsURLDefaultHost)
    test(_TestAuthenticatedUser)
    test(_TestAssetDownload(
      "operation-request-line/download-release-asset",
      "49000",
      _DownloadTests._reply(200, "a\x00b"),
      "a\x00b"))
    test(_TestAssetDownload(
      "operation-request-line/download-release-asset-oo",
      "49001",
      _DownloadTests._reply(200, "b\x00a"),
      "b\x00a" where oo = true))

    test(_TestFollowsNextPage[User](
      "user/followers/follows-next-page",
      "48274",
      JSONArray.push(_TestUserJSON("first")).print(),
      JSONArray.push(_TestUserJSON("second")).print(),
      "login_first",
      "login_second",
      {(user: User): String => user.login } val,
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        GetUserFollowers._apply_at(base_url, "octocat", creds)
      } val))

    for (name, port, oo, options) in
      [ ("", "52000", false, false)
        ("-oo", "52001", true, false)
        ("/options", "52002", false, true)
        ("-oo/options", "52003", true, true) ].values()
    do
      let path = if oo then "/mock" else "/repos/a%2Fb/r%20x" end
      let query =
        if options then "?per_page=7&affiliation=outside&permission=push"
        else ""
        end
      test(_TestOperationRequestLine[PaginatedList[Collaborator]](
        "operation-request-line/get-repository-collaborators" + name,
        port,
        "GET " + path + "/collaborators" + query + " HTTP/1.1",
        {(base: String, creds: req.Credentials)(oo, options)
          : Promise[(PaginatedList[Collaborator] | req.RequestError)]
        =>
          _CollaboratorTests.request(base, creds, oo, options)
        } val where authenticated = true))
    end
    let affiliations: Array[(String, String, CollaboratorAffiliation)] val =
      [ ("outside", "52004", OutsideCollaborators)
        ("direct", "52005", DirectCollaborators)
        ("all", "52006", AllCollaborators) ]
    for (value, port, affiliation) in affiliations.values() do
      test(_TestOperationRequestLine[PaginatedList[Collaborator]](
        "operation-request-line/get-repository-collaborators/" + value,
        port,
        "GET /repos/o/r/collaborators?affiliation=" + value + " HTTP/1.1",
        {(base: String, creds: req.Credentials)(affiliation)
          : Promise[(PaginatedList[Collaborator] | req.RequestError)]
        =>
          GetRepositoryCollaborators._apply_at(
            base, "o", "r", creds where affiliation = affiliation)
        } val where authenticated = true))
    end
    let permissions: Array[(String, String, CollaboratorPermission)] val =
      [ ("pull", "52007", PullPermission)
        ("triage", "52008", TriagePermission)
        ("moderate", "52009", ModeratePermission)
        ("push", "52010", PushPermission)
        ("maintain", "52011", MaintainPermission)
        ("admin", "52012", AdminPermission) ]
    for (value, port, permission) in permissions.values() do
      test(_TestOperationRequestLine[PaginatedList[Collaborator]](
        "operation-request-line/get-repository-collaborators/" + value,
        port,
        "GET /repos/o/r/collaborators?permission=" + value + " HTTP/1.1",
        {(base: String, creds: req.Credentials)(permission)
          : Promise[(PaginatedList[Collaborator] | req.RequestError)]
        =>
          GetRepositoryCollaborators._apply_at(
            base, "o", "r", creds where permission = permission)
        } val where authenticated = true))
    end
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/collaborator-user-credentials",
      "52013",
      "GET /users/login_one/repos HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let json = JSONNav(_CollaboratorTests.entry("one"))
          let item = CollaboratorJSONConverter(json, creds)?
          item.user._get_repos_at(base)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[String] val](
      "operation-request-line/set-repository-topics",
      "51920",
      "PUT /repos/a%2Fb/r%20x/topics HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryTopicsOrError]
      =>
        SetRepositoryTopics._apply_at(base, "a/b", "r x", ["one"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[String] val](
      "operation-request-line/set-repository-topics-oo",
      "51921",
      "PUT /mock/topics HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryTopicsOrError]
      =>
        _SetRepositoryTopicsTests.via_repo(base, creds, ["one"])
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/rerun-workflow-run",
      "49600",
      "POST /repos/a%2Fb/r%20x/actions/runs/52053764139/rerun HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunWorkflowRun._apply_at(base_url, "a/b", "r x", 52053764139, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/rerun-workflow-run-oo",
      "49601",
      "POST /mock/rerun HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.rerun()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/rerun-workflow-job",
      "50700",
      "POST /repos/a%2Fb/r%20x/actions/jobs/161392440359/rerun HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunWorkflowJob._apply_at(base_url, "a/b", "r x", 161392440359, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/rerun-workflow-job-oo",
      "50701",
      "POST /mock/actions/jobs/161392440360/rerun HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.rerun_workflow_job(161392440360)
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/rerun-failed-workflow-jobs",
      "49602",
      "POST /repos/a%2Fb/r%20x/actions/runs/52053764139/" +
        "rerun-failed-jobs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        RerunFailedWorkflowJobs._apply_at(
          base_url, "a/b", "r x", 52053764139, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/rerun-failed-workflow-jobs-oo",
      "49603",
      "POST /mock/rerun-failed-jobs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.rerun_failed_jobs()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/cancel-workflow-run",
      "49604",
      "POST /repos/a%2Fb/r%20x/actions/runs/52053764139/cancel HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        CancelWorkflowRun._apply_at(base_url, "a/b", "r x", 52053764139, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunRequestAccepted](
      "operation-request-line/cancel-workflow-run-oo",
      "49605",
      "POST /mock/cancel HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunRequestOrError]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.cancel()
        else
          Promise[WorkflowRunRequestOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowArtifact](
      "operation-request-line/get-workflow-artifact",
      "48950",
      "GET /repos/a%2Fb/r%20x/actions/artifacts/17906341241 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowArtifactOrError]
      =>
        GetWorkflowArtifact._apply_at(
          base_url, "a/b", "r x", 17906341241, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowArtifact](
      "operation-request-line/get-workflow-artifact-oo",
      "48951",
      "GET /mock/actions/artifacts/17906341241 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowArtifactOrError]
      =>
        try
          let obj = _WorkflowDispatchTests.repo(base_url, creds)?
          obj.get_workflow_artifact(17906341241)
        else
          Promise[WorkflowArtifactOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-workflow-artifact",
      "50500",
      "DELETE /repos/a%2Fb/r%20x/actions/artifacts/17906341241 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteWorkflowArtifact._apply_at(
          base_url, "a/b", "r x", 17906341241, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-workflow-artifact-oo",
      "50501",
      "DELETE /mock/actions/artifacts/17906341241 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          let obj = _WorkflowDispatchTests.repo(base_url, creds)?
          obj.delete_workflow_artifact(17906341241)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-actions-cache",
      "51800",
      "DELETE /repos/a%2Fb/r%20x/actions/caches/12568062220 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteActionsCache._apply_at(base_url, "a/b", "r x", 12568062220, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-actions-cache-oo",
      "51801",
      "DELETE /mock/actions/caches/12568062220 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          let obj = _WorkflowDispatchTests.repo(base_url, creds)?
          obj.delete_actions_cache(12568062220)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[OrganizationIssueField] val](
      "operation-request-line/get-organization-issue-fields",
      "54000",
      "GET /orgs/a%2Fb%20%23%25/issue-fields HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[OrganizationIssueFieldsOrError]
      =>
        GetOrganizationIssueFields._apply_at(base, "a/b #%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[(String, I64)] val](
      "operation-request-line/get-repository-languages",
      "53000",
      "GET /repos/a%2Fb/r%20x/languages HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryLanguagesOrError]
      =>
        GetRepositoryLanguages._apply_at(base, "a/b", "r x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[(String, I64)] val](
      "operation-request-line/get-repository-languages-oo",
      "53001",
      "GET /custom/languages HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryLanguagesOrError]
      =>
        try
          let data = _TestRepositoryJSON("x")
            .update("languages_url", base + "/custom/languages")
          RepositoryJSONConverter(JSONNav(data), creds)?.get_languages()
        else
          Promise[RepositoryLanguagesOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[String]](
      "operation-request-line/get-repository-topics",
      "51900",
      "GET /repos/a%2Fb/r%20x/topics HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[String] | req.RequestError)]
      =>
        GetRepositoryTopics._apply_at(base, "a/b", "r x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[String]](
      "operation-request-line/get-repository-topics-oo",
      "51901",
      "GET /mock/topics HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[String] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.get_topics()
        else
          Promise[(PaginatedList[String] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[String]](
      "operation-request-line/get-repository-topics/size",
      "51902",
      "GET /repos/a%2Fb/r%20x/topics?per_page=9 HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[String] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryTopics._apply_at(base, "a/b", "r x", creds, size)
        else
          Promise[(PaginatedList[String] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[String]](
      "operation-request-line/get-repository-topics-oo/size",
      "51903",
      "GET /mock/topics?per_page=3 HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[String] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.get_topics(MakePerPage(3) as PerPage)
        else
          Promise[(PaginatedList[String] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches",
      "51700",
      "GET /repos/a%2Fb/r%20x/actions/caches HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        GetRepositoryActionsCaches._apply_at(base, "a/b", "r x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches-oo",
      "51701",
      "GET /mock/actions/caches HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.get_actions_caches()
        else
          Promise[(PaginatedList[ActionsCache] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches/filters",
      "51702",
      "GET /repos/a%2Fb/r%20x/actions/caches?per_page=9" +
        "&ref=refs%2Fheads%2Fa%2Fb" +
        "&key=ci%20%26%2B%25&sort=size_in_bytes&direction=asc HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryActionsCaches._apply_at(
            base,
            "a/b",
            "r x",
            creds,
            size,
            "refs/heads/a/b",
            "ci &+%",
            SortBySizeInBytes,
            SortAscending)
        else
          Promise[(PaginatedList[ActionsCache] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches-oo/filters",
      "51703",
      "GET /mock/actions/caches?per_page=9" +
        "&ref=refs%2Fheads%2Fa%2Fb" +
        "&key=ci%20%26%2B%25&sort=size_in_bytes&direction=asc HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          let size = MakePerPage(9) as PerPage
          repo.get_actions_caches(
            size, "refs/heads/a/b", "ci &+%", SortBySizeInBytes, SortAscending)
        else
          Promise[(PaginatedList[ActionsCache] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches/created",
      "51704",
      "GET /repos/a%2Fb/r%20x/actions/caches?sort=created_at HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        GetRepositoryActionsCaches._apply_at(
          base, "a/b", "r x", creds where
            sort = SortByCreatedAt)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches-oo/created",
      "51705",
      "GET /mock/actions/caches?sort=created_at HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.get_actions_caches(where sort = SortByCreatedAt)
        else
          Promise[(PaginatedList[ActionsCache] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches/last",
      "51706",
      "GET /repos/a%2Fb/r%20x/actions/caches?sort=last_accessed_at" +
        "&direction=desc HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        GetRepositoryActionsCaches._apply_at(
          base, "a/b", "r x", creds where
            sort = SortByLastAccessedAt, direction = SortDescending)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches-oo/last",
      "51707",
      "GET /mock/actions/caches?sort=last_accessed_at&direction=desc HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.get_actions_caches(
            where sort = SortByLastAccessedAt, direction = SortDescending)
        else
          Promise[(PaginatedList[ActionsCache] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches/size",
      "51720",
      "GET /repos/o/r/actions/caches?per_page=9 HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryActionsCaches._apply_at(base, "o", "r", creds, size)
        else
          Promise[(PaginatedList[ActionsCache] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches/key",
      "51721",
      "GET /repos/o/r/actions/caches?key=build HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        GetRepositoryActionsCaches._apply_at(
          base, "o", "r", creds where key = "build")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches/ref",
      "51722",
      "GET /repos/o/r/actions/caches?ref=refs%2Fheads%2Fmain HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        GetRepositoryActionsCaches._apply_at(
          base, "o", "r", creds where git_ref = "refs/heads/main")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[ActionsCache]](
      "operation-request-line/get-repository-actions-caches/direction",
      "51723",
      "GET /repos/o/r/actions/caches?direction=asc HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[ActionsCache] | req.RequestError)]
      =>
        GetRepositoryActionsCaches._apply_at(
          base, "o", "r", creds where direction = SortAscending)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-repository-workflow-artifacts/name",
      "48965",
      "GET /repos/o/r/actions/artifacts?name=build HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetRepositoryWorkflowArtifacts._apply_at(
          base_url, "o", "r", creds where artifact_name = "build")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-workflow-run-artifacts/direction",
      "48966",
      "GET /repos/o/r/actions/runs/7/artifacts?direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetWorkflowRunArtifacts._apply_at(
          base_url, "o", "r", 7, creds where direction = SortAscending)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-workflow-run-artifacts/size",
      "48967",
      "GET /repos/o/r/actions/runs/7/artifacts?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetWorkflowRunArtifacts._apply_at(base_url, "o", "r", 7, creds, size)
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-repository-workflow-artifacts",
      "48952",
      "GET /repos/a%2Fb/r%20x/actions/artifacts HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetRepositoryWorkflowArtifacts._apply_at(base_url, "a/b", "r x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-repository-workflow-artifacts/filter",
      "48953",
      "GET /repos/a%2Fb/r%20x/actions/artifacts" +
        "?per_page=9&name=ci%2Fx%20%26%2B HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryWorkflowArtifacts._apply_at(
            base_url, "a/b", "r x", creds, size, "ci/x &+")
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-repository-workflow-artifacts-oo",
      "48954",
      "GET /mock/actions/artifacts HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          let obj = _WorkflowDispatchTests.repo(base_url, creds)?
          obj.get_workflow_artifacts()
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-repository-workflow-artifacts-oo/filter",
      "48955",
      "GET /mock/actions/artifacts?per_page=9&name=ci%2Fx%20%26%2B HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _WorkflowDispatchTests.repo(base_url, creds)?
          obj.get_workflow_artifacts(size, "ci/x &+")
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-workflow-run-artifacts",
      "48956",
      "GET /repos/a%2Fb/r%20x/actions/runs/51923972304/artifacts HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        GetWorkflowRunArtifacts._apply_at(
          base_url, "a/b", "r x", 51923972304, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-workflow-run-artifacts/filter",
      "48957",
      "GET /repos/a%2Fb/r%20x/actions/runs/51923972304/artifacts" +
        "?per_page=9&name=ci%2Fx%20%26%2B&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetWorkflowRunArtifacts._apply_at(
            base_url,
            "a/b",
            "r x",
            51923972304,
            creds,
            size,
            "ci/x &+",
            SortAscending)
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-workflow-run-artifacts-oo",
      "48958",
      "GET /mock/artifacts HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          let obj = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          obj.get_artifacts()
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowArtifact]](
      "operation-request-line/get-workflow-run-artifacts-oo/filter",
      "48959",
      "GET /mock/artifacts" +
        "?per_page=9&name=ci%2Fx%20%26%2B&direction=desc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          obj.get_artifacts(size, "ci/x &+", SortDescending)
        else
          Promise[(PaginatedList[WorkflowArtifact] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))

    test(_TestOperationRequestLine[CommitStatus](
      "operation-request-line/create-commit-status",
      "48930",
      "POST /repos/a%2Fb/r%20x/statuses/c%2Fd HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        CreateCommitStatus._apply_at(
          base_url, "a/b", "r x", "c/d", StatePending, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[CommitStatus](
      "operation-request-line/create-commit-status-oo",
      "48931",
      "POST /mock/c%2Fd HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitStatusOrError]
      =>
        try
          let repo = _CreateStatusTests.repo(base_url + "/mock/{sha}", creds)?
          repo.create_commit_status("c/d", StatePending)
        else
          Promise[CommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitStatus]](
      "operation-request-line/get-commit-statuses",
      "48910",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/statuses HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        GetCommitStatuses._apply_at(base_url, "a/b", "r x", "heads/x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitStatus]](
      "operation-request-line/get-commit-statuses/size",
      "48911",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/statuses" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCommitStatuses._apply_at(
            base_url, "a/b", "r x", "heads/x", creds, size)
        else
          Promise[(PaginatedList[CommitStatus] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitStatus]](
      "operation-request-line/get-commit-statuses-oo",
      "48912",
      "GET /custom/statuses HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_statuses()
        else
          Promise[(PaginatedList[CommitStatus] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitStatus]](
      "operation-request-line/get-commit-statuses-oo/size",
      "48913",
      "GET /custom/statuses?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_statuses(size)
        else
          Promise[(PaginatedList[CommitStatus] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitStatus]](
      "operation-request-line/get-commit-statuses-summary-oo",
      "48914",
      "GET /custom/statuses HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_statuses()
        else
          Promise[(PaginatedList[CommitStatus] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitStatus]](
      "operation-request-line/get-commit-statuses-summary-oo/size",
      "48915",
      "GET /custom/statuses?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitStatus] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_statuses(size)
        else
          Promise[(PaginatedList[CommitStatus] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CombinedCommitStatus](
      "operation-request-line/get-combined-commit-status",
      "48916",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/status HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CombinedCommitStatusOrError]
      =>
        GetCombinedCommitStatus._apply_at(
          base_url, "a/b", "r x", "heads/x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[CombinedCommitStatus](
      "operation-request-line/get-combined-commit-status/size",
      "48917",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/status?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CombinedCommitStatusOrError]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCombinedCommitStatus._apply_at(
            base_url, "a/b", "r x", "heads/x", creds, size)
        else
          Promise[CombinedCommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CombinedCommitStatus](
      "operation-request-line/get-combined-commit-status-oo",
      "48918",
      "GET /custom/status HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CombinedCommitStatusOrError]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_combined_status()
        else
          Promise[CombinedCommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CombinedCommitStatus](
      "operation-request-line/get-combined-commit-status-oo/size",
      "48919",
      "GET /custom/status?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CombinedCommitStatusOrError]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_combined_status(size)
        else
          Promise[CombinedCommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CombinedCommitStatus](
      "operation-request-line/get-combined-commit-status-summary-oo",
      "48920",
      "GET /custom/status HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CombinedCommitStatusOrError]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_combined_status()
        else
          Promise[CombinedCommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CombinedCommitStatus](
      "operation-request-line/get-combined-commit-status-summary-oo/size",
      "48921",
      "GET /custom/status?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CombinedCommitStatusOrError]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_combined_status(size)
        else
          Promise[CombinedCommitStatusOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CheckRun](
      "operation-request-line/get-check-run",
      "48850",
      "GET /repos/a%2Fb/r%20x/check-runs/160484877392 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CheckRunOrError] =>
        GetCheckRun._apply_at(base_url, "a/b", "r x", 160484877392, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[CheckRun](
      "operation-request-line/get-check-run-oo",
      "48851",
      "GET /mock/check-runs/160484877396 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CheckRunOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_check_run(160484877396)
        else
          Promise[CheckRunOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CheckSuite](
      "operation-request-line/get-check-suite",
      "52500",
      "GET /repos/a%2Fb/r%20x/check-suites/142037681198 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CheckSuiteOrError] =>
        GetCheckSuite._apply_at(base_url, "a/b", "r x", 142037681198, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[CheckSuite](
      "operation-request-line/get-check-suite-oo",
      "52501",
      "GET /mock/check-suites/142037681357 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CheckSuiteOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_check_suite(142037681357)
        else
          Promise[CheckSuiteOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRunAnnotation]](
      "operation-request-line/get-check-run-annotations",
      "50600",
      "GET /repos/a%2Fb/r%20x/check-runs/161373622260/annotations HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        GetCheckRunAnnotations._apply_at(
          base_url, "a/b", "r x", 161373622260, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRunAnnotation]](
      "operation-request-line/get-check-run-annotations/size",
      "50601",
      "GET /repos/a%2Fb/r%20x/check-runs/161373622261/annotations" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCheckRunAnnotations._apply_at(
            base_url, "a/b", "r x", 161373622261, creds, size)
        else
          Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRunAnnotation]](
      "operation-request-line/get-check-run-annotations-oo",
      "50602",
      "GET /mock/check-runs/161373622262/annotations HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_check_run_annotations(161373622262)
        else
          Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRunAnnotation]](
      "operation-request-line/get-check-run-annotations-oo/size",
      "50603",
      "GET /mock/check-runs/161373622263/annotations?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          let size = MakePerPage(9) as PerPage
          repo.get_check_run_annotations(161373622263, size)
        else
          Promise[(PaginatedList[CheckRunAnnotation] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-check-suite-runs",
      "52300",
      "GET /repos/a%2Fb/r%20x/check-suites/161373622260/check-runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCheckSuiteRuns._apply_at(base_url, "a/b", "r x", 161373622260, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-check-suite-runs/filters",
      "52301",
      "GET /repos/a%2Fb/r%20x/check-suites/161373622261/check-runs" +
        "?per_page=9&check_name=a%2Fb&status=completed&filter=all HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCheckSuiteRuns._apply_at(
            base_url,
            "a/b",
            "r x",
            161373622261,
            creds,
            size,
            "a/b",
            CompletedChecks,
            AllCheckRuns)
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-check-suite-runs-oo",
      "52302",
      "GET /mock/check-suites/161373622262/check-runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_check_suite_runs(161373622262)
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-check-suite-runs-oo/filters",
      "52303",
      "GET /mock/check-suites/161373622263/check-runs" +
        "?per_page=9&check_name=a%2Fb&status=completed&filter=all HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          let size = MakePerPage(9) as PerPage
          repo.get_check_suite_runs(
            161373622263, size, "a/b", CompletedChecks, AllCheckRuns)
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs",
      "48852",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/name",
      "48853",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?check_name=CI%20%26%20test HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where check_name = "CI & test")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/queued",
      "48854",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?status=queued HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where status = QueuedChecks)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/running",
      "48855",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?status=in_progress HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where status = InProgressChecks)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/completed",
      "48856",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?status=completed HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where status = CompletedChecks)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/latest",
      "48857",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?filter=latest HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where filter = LatestCheckRuns)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/all",
      "48858",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?filter=all HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where filter = AllCheckRuns)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/app",
      "48859",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?app_id=87654321000 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        GetCommitCheckRuns._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where app_id = 87654321000)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/size",
      "48860",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCommitCheckRuns._apply_at(
            base_url, "a/b", "r x", "heads/x", creds, size)
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs/filters",
      "48861",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-runs" +
        "?per_page=9&check_name=a%2Fb&status=completed" +
        "&filter=all&app_id=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCommitCheckRuns._apply_at(
            base_url,
            "a/b",
            "r x",
            "heads/x",
            creds,
            size,
            "a/b",
            CompletedChecks,
            AllCheckRuns,
            5)
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs-oo/filters",
      "48862",
      "GET /custom/check-runs" +
        "?per_page=9&check_name=a%2Fb&status=completed" +
        "&filter=all&app_id=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_check_runs(size, "a/b", CompletedChecks, AllCheckRuns, 5)
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs-oo",
      "48863",
      "GET /custom/check-runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_check_runs()
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs-summary-oo/filters",
      "48864",
      "GET /custom/check-runs" +
        "?per_page=9&check_name=a%2Fb&status=completed" +
        "&filter=all&app_id=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_check_runs(size, "a/b", CompletedChecks, AllCheckRuns, 5)
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckRun]](
      "operation-request-line/get-commit-check-runs-summary-oo",
      "48865",
      "GET /custom/check-runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckRun] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_check_runs()
        else
          Promise[(PaginatedList[CheckRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites",
      "52400",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-suites HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        GetCommitCheckSuites._apply_at(base_url, "a/b", "r x", "heads/x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites/name",
      "52401",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-suites" +
        "?check_name=CI%20%26%20test HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        GetCommitCheckSuites._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where check_name = "CI & test")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites/app",
      "52402",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-suites" +
        "?app_id=87654321000 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        GetCommitCheckSuites._apply_at(
          base_url, "a/b", "r x", "heads/x", creds
          where app_id = 87654321000)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites/size",
      "52403",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-suites" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCommitCheckSuites._apply_at(
            base_url, "a/b", "r x", "heads/x", creds, size)
        else
          Promise[(PaginatedList[CheckSuite] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites/filters",
      "52404",
      "GET /repos/a%2Fb/r%20x/commits/heads%2Fx/check-suites" +
        "?per_page=9&check_name=a%2Fb&app_id=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetCommitCheckSuites._apply_at(
            base_url,
            "a/b",
            "r x",
            "heads/x",
            creds,
            size,
            "a/b",
            5)
        else
          Promise[(PaginatedList[CheckSuite] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites-oo/filters",
      "52405",
      "GET /custom/check-suites?per_page=9&check_name=a%2Fb&app_id=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_check_suites(size, "a/b", 5)
        else
          Promise[(PaginatedList[CheckSuite] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites-oo",
      "52406",
      "GET /custom/check-suites HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitJSONConverter(JSONNav(obj), "", creds)?
          commit.get_check_suites()
        else
          Promise[(PaginatedList[CheckSuite] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites-summary-oo/filters",
      "52407",
      "GET /custom/check-suites?per_page=9&check_name=a%2Fb&app_id=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_check_suites(size, "a/b", 5)
        else
          Promise[(PaginatedList[CheckSuite] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CheckSuite]](
      "operation-request-line/get-commit-check-suites-summary-oo",
      "52408",
      "GET /custom/check-suites HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CheckSuite] | req.RequestError)]
      =>
        try
          let obj = _TestCommitJSON("x").update("url", base_url + "/custom")
          let commit = CommitSummaryJSONConverter(JSONNav(obj), creds)?
          commit.get_check_suites()
        else
          Promise[(PaginatedList[CheckSuite] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Workflow]](
      "operation-request-line/get-repository-workflows",
      "49110",
      "GET /repos/a%2Fb/r%20x/actions/workflows HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Workflow] | req.RequestError)]
      =>
        GetRepositoryWorkflows._apply_at(base_url, "a/b", "r x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Workflow]](
      "operation-request-line/get-repository-workflows/size",
      "49111",
      "GET /repos/a%2Fb/r%20x/actions/workflows?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Workflow] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryWorkflows._apply_at(base_url, "a/b", "r x", creds, size)
        else
          Promise[(PaginatedList[Workflow] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Workflow]](
      "operation-request-line/get-repository-workflows-oo",
      "49112",
      "GET /mock/actions/workflows HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Workflow] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_workflows()
        else
          Promise[(PaginatedList[Workflow] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Workflow]](
      "operation-request-line/get-repository-workflows-oo/size",
      "49113",
      "GET /mock/actions/workflows?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Workflow] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_workflows(size)
        else
          Promise[(PaginatedList[Workflow] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Workflow](
      "operation-request-line/get-workflow",
      "49114",
      "GET /repos/a%2Fb/r%20x/actions/workflows/x%2Fy%20%23%25.yml HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[WorkflowOrError] =>
        GetWorkflow._apply_at(base_url, "a/b", "r x", "x/y #%.yml", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Workflow](
      "operation-request-line/get-workflow-oo",
      "49115",
      "GET /mock/actions/workflows/11889185 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[WorkflowOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_workflow("11889185")
        else
          Promise[WorkflowOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/enable-workflow",
      "51200",
      "PUT /repos/a%2Fb/r%20x/actions/workflows/" +
        "x%2Fy%20%23.yml/enable HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.DeletedOrError] =>
        EnableWorkflow._apply_at(base, "a/b", "r x", "x/y #.yml", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/enable-workflow-oo",
      "51201",
      "PUT /custom/enable HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _WorkflowTests.workflow(base + "/custom", creds)?.enable()
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/disable-workflow",
      "51202",
      "PUT /repos/a%2Fb/r%20x/actions/workflows/" +
        "x%2Fy%20%23.yml/disable HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.DeletedOrError] =>
        DisableWorkflow._apply_at(base, "a/b", "r x", "x/y #.yml", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/disable-workflow-oo",
      "51203",
      "PUT /custom/disable HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _WorkflowTests.workflow(base + "/custom", creds)?.disable()
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-workflow-runs",
      "49116",
      "GET /repos/a%2Fb/r%20x/actions/workflows/pr.yml/runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at(base_url, "a/b", "r x", "pr.yml", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-workflow-runs/branch",
      "49117",
      "GET /repos/a%2Fb/r%20x/actions/workflows/x%2Fy%20%23%25.yml/runs" +
        "?branch=a%2Fb%20%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at(
          base_url, "a/b", "r x", "x/y #%.yml", creds where branch = "a/b &")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-workflow-runs/event",
      "49118",
      "GET /repos/a%2Fb/r%20x/actions/workflows/11889185/runs" +
        "?event=push HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at(
          base_url, "a/b", "r x", "11889185", creds where event = "push")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-workflow-runs/head",
      "49119",
      "GET /repos/a%2Fb/r%20x/actions/workflows/pr.yml/runs" +
        "?head_sha=abc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetWorkflowRuns._apply_at(
          base_url, "a/b", "r x", "pr.yml", creds where head_sha = "abc")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-workflow-runs/size",
      "49120",
      "GET /repos/a%2Fb/r%20x/actions/workflows/pr.yml/runs" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetWorkflowRuns._apply_at(
            base_url, "a/b", "r x", "pr.yml", creds where per_page = size)
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-workflow-runs-oo",
      "49121",
      "GET /custom/runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          let wf = _WorkflowTests.workflow(base_url + "/custom", creds)?
          wf.get_runs()
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-workflow-runs-oo/filters",
      "49122",
      "GET /custom/runs" +
        "?branch=a%2Fb&event=pull_request&head_sha=abc&per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let wf = _WorkflowTests.workflow(base_url + "/custom", creds)?
          wf.get_runs("a/b", "pull_request", "abc", size)
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowJob](
      "operation-request-line/get-workflow-job",
      "48834",
      "GET /repos/a%2Fb/r%20x/actions/jobs/160449565654 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowJobOrError]
      =>
        GetWorkflowJob._apply_at(base_url, "a/b", "r x", 160449565654, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowJob](
      "operation-request-line/get-workflow-job-oo",
      "48835",
      "GET /mock/actions/jobs/160449565656 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowJobOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_workflow_job(160449565656)
        else
          Promise[WorkflowJobOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-attempt-jobs",
      "50800",
      "GET /repos/a%2Fb/r%20x/actions/runs/52198914730/" +
        "attempts/2/jobs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunAttemptJobs._apply_at(
          base_url, "a/b", "r x", 52198914730, 2, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-attempt-jobs/size",
      "50801",
      "GET /repos/a%2Fb/r%20x/actions/runs/52198914730/" +
        "attempts/3/jobs?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetWorkflowRunAttemptJobs._apply_at(
            base_url, "a/b", "r x", 52198914730, 3, creds, size)
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-attempt-jobs-oo",
      "50802",
      "GET /mock/attempts/4/jobs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          run.get_attempt_jobs(4)
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-attempt-jobs-oo/size",
      "50803",
      "GET /mock/attempts/5/jobs?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          let run = _WorkflowArtifactTests.run(base_url + "/mock", creds)?
          let size = MakePerPage(9) as PerPage
          run.get_attempt_jobs(5, size)
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-jobs",
      "48836",
      "GET /repos/a%2Fb/r%20x/actions/runs/51896431005/jobs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunJobs._apply_at(base_url, "a/b", "r x", 51896431005, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-jobs/latest",
      "48837",
      "GET /repos/a%2Fb/r%20x/actions/runs/51896431005/jobs" +
        "?filter=latest HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunJobs._apply_at(
          base_url, "a/b", "r x", 51896431005, creds
          where filter = LatestWorkflowJobs)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-jobs/size",
      "48838",
      "GET /repos/a%2Fb/r%20x/actions/runs/51896431005/jobs" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetWorkflowRunJobs._apply_at(
            base_url, "a/b", "r x", 51896431005, creds, size)
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-jobs-oo",
      "48839",
      "GET /custom/jobs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          let obj = _WorkflowRunTests.data("run")
            .update("jobs_url", base_url + "/custom/jobs")
          let runs = JSONObject.update("workflow_runs", JSONArray.push(obj))
          let convert =
            _NamedArrayPage[WorkflowRun](
              "workflow_runs",
              WorkflowRunJSONConverter)
          let page = convert(JSONNav(runs), "", creds)?
          page.results(0)?.get_jobs()
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-jobs-oo/all",
      "48844",
      "GET /custom/jobs?per_page=9&filter=all HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let run = _WorkflowJobTests.run(base_url + "/custom/jobs", creds)?
          run.get_jobs(size, AllWorkflowJobs)
        else
          Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowJob]](
      "operation-request-line/get-workflow-run-jobs/all",
      "48845",
      "GET /repos/a%2Fb/r%20x/actions/runs/51896431005/jobs" +
        "?filter=all HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowJob] | req.RequestError)]
      =>
        GetWorkflowRunJobs._apply_at(
          base_url, "a/b", "r x", 51896431005, creds
          where filter = AllWorkflowJobs)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRun](
      "operation-request-line/get-workflow-run",
      "48820",
      "GET /repos/a%2Fb/r%20x/actions/runs/51896431005 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunOrError]
      =>
        GetWorkflowRun._apply_at(base_url, "a/b", "r x", 51896431005, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRun](
      "operation-request-line/get-workflow-run-oo",
      "48821",
      "GET /mock/actions/runs/51896431006 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_workflow_run(51896431006)
        else
          Promise[WorkflowRunOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunAttempt](
      "operation-request-line/get-workflow-run-attempt",
      "50900",
      "GET /repos/a%2Fb/r%20x/actions/runs/51896431005/attempts/2 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunAttemptOrError]
      =>
        GetWorkflowRunAttempt._apply_at(
          base_url, "a/b", "r x", 51896431005, 2, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowRunAttempt](
      "operation-request-line/get-workflow-run-attempt-oo",
      "50901",
      "GET /mock/attempts/3 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowRunAttemptOrError]
      =>
        try
          let obj = _WorkflowRunTests.data("run")
            .update("url", base_url + "/mock")
            .update("run_attempt", I64(4))
          WorkflowRunJSONConverter(JSONNav(obj), creds)?.get_attempt(3)
        else
          Promise[WorkflowRunAttemptOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-repository-workflow-runs",
      "48822",
      "GET /repos/a%2Fb/r%20x/actions/runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetRepositoryWorkflowRuns._apply_at(base_url, "a/b", "r x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-repository-workflow-runs/branch",
      "48823",
      "GET /repos/a%2Fb/r%20x/actions/runs?branch=a%2Fb%20%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetRepositoryWorkflowRuns._apply_at(
          base_url, "a/b", "r x", creds
          where branch = "a/b &")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-repository-workflow-runs/event",
      "48824",
      "GET /repos/a%2Fb/r%20x/actions/runs?event=push HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetRepositoryWorkflowRuns._apply_at(
          base_url, "a/b", "r x", creds
          where event = "push")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-repository-workflow-runs/head",
      "48825",
      "GET /repos/a%2Fb/r%20x/actions/runs?head_sha=abc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        GetRepositoryWorkflowRuns._apply_at(
          base_url, "a/b", "r x", creds
          where head_sha = "abc")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-repository-workflow-runs/size",
      "48826",
      "GET /repos/a%2Fb/r%20x/actions/runs?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryWorkflowRuns._apply_at(
            base_url, "a/b", "r x", creds
            where per_page = size)
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-repository-workflow-runs-oo",
      "48827",
      "GET /mock/actions/runs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_workflow_runs()
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[WorkflowRun]](
      "operation-request-line/get-repository-workflow-runs-oo/filters",
      "48828",
      "GET /mock/actions/runs" +
        "?branch=a%2Fb&event=pull_request&head_sha=abc&per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_workflow_runs("a/b", "pull_request", "abc", size)
        else
          Promise[(PaginatedList[WorkflowRun] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-organization-package",
      "48811",
      "DELETE /orgs/a%20b/packages/npm/%40a%2Fb%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteOrganizationPackage._apply_at(
          base_url, "a b", NpmPackage, "@a/b#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-organization-package-oo",
      "48812",
      "DELETE /stored%2Fpkg HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        let pkg = _PackageVersionTests.pkg(base_url + "/stored%2Fpkg", creds)
        pkg.delete()
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-organization-package-version",
      "48813",
      "DELETE /orgs/a%20b/packages/npm/nightly%2Fpkg%252F" +
        "/versions/4700500002 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteOrganizationPackageVersion._apply_at(
          base_url, "a b", NpmPackage, "nightly/pkg%2F", 4700500002, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-organization-package-version-oo",
      "48814",
      "DELETE /stored%2Fpkg/versions/4700500002 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        let pkg = _PackageVersionTests.pkg(base_url + "/stored%2Fpkg", creds)
        pkg.delete_version(4700500002)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PackageVersion]](
      "operation-request-line/get-organization-package-versions",
      "48800",
      "GET /orgs/a%20b/packages/npm/%40a%2Fb%23%25/versions HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        GetOrganizationPackageVersions._apply_at(
          base_url, "a b", NpmPackage, "@a/b#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PackageVersion]](
      "operation-request-line/get-organization-package-versions/per-page",
      "48801",
      "GET /orgs/a%20b/packages/npm/%40a%2Fb%23%25/versions" +
        "?per_page=8 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        try
          let size = MakePerPage(8) as PerPage
          GetOrganizationPackageVersions._apply_at(
            base_url, "a b", NpmPackage, "@a/b#%", creds, size)
        else
          Promise[(PaginatedList[PackageVersion] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PackageVersion]](
      "operation-request-line/get-organization-package-versions/state",
      "48802",
      "GET /orgs/a%20b/packages/npm/%40a%2Fb%23%25/versions" +
        "?state=active HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        GetOrganizationPackageVersions._apply_at(
          base_url, "a b", NpmPackage, "@a/b#%", creds
          where state = ActivePackageVersion)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PackageVersion]](
      "operation-request-line/get-organization-package-versions-oo",
      "48803",
      "GET /my%2Fpkg/versions?state=deleted&per_page=8 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        let pkg = _PackageVersionTests.pkg(base_url + "/my%2Fpkg", creds)
        try
          let size = MakePerPage(8) as PerPage
          pkg.get_versions(size, DeletedPackageVersion)
        else
          Promise[(PaginatedList[PackageVersion] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PackageVersion]](
      "operation-request-line/get-organization-package-versions-oo/defaults",
      "48810",
      "GET /my%2Fpkg/versions HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PackageVersion] | req.RequestError)]
      =>
        _PackageVersionTests.pkg(base_url + "/my%2Fpkg", creds).get_versions()
      } val where authenticated = true))
    test(_TestOperationRequestLine[PackageVersion](
      "operation-request-line/get-organization-package-version",
      "48804",
      "GET /orgs/a%20b/packages/npm/%40a%2Fb%23%25/versions" +
        "/4700500001 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PackageVersionOrError]
      =>
        GetOrganizationPackageVersion._apply_at(
          base_url, "a b", NpmPackage, "@a/b#%", 4700500001, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PackageVersion](
      "operation-request-line/get-organization-package-version-oo",
      "48805",
      "GET /my%2Fpkg/versions/4700500002 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PackageVersionOrError]
      =>
        let pkg = _PackageVersionTests.pkg(base_url + "/my%2Fpkg", creds)
        pkg.get_version(4700500002)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[OrganizationPackage]](
      "operation-request-line/get-organization-packages",
      "48791",
      "GET /orgs/a%2Fb/packages?package_type=maven HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
      =>
        GetOrganizationPackages._apply_at(
          base_url, "a/b", MavenPackage, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[OrganizationPackage]](
      "operation-request-line/get-organization-packages/per-page",
      "48792",
      "GET /orgs/a%2Fb/packages?package_type=container&per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetOrganizationPackages._apply_at(
            base_url, "a/b", ContainerPackage, creds, size)
        else
          Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[OrganizationPackage]](
      "operation-request-line/get-organization-packages/visibility",
      "48793",
      "GET /orgs/a%2Fb/packages?package_type=container&visibility=private" +
        " HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
      =>
        GetOrganizationPackages._apply_at(
          base_url, "a/b", ContainerPackage, creds
          where visibility = PrivatePackage)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[OrganizationPackage]](
      "operation-request-line/get-organization-packages/both",
      "48794",
      "GET /orgs/a%2Fb/packages?package_type=container" +
        "&visibility=internal&per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetOrganizationPackages._apply_at(
            base_url, "a/b", ContainerPackage, creds, size, InternalPackage)
        else
          Promise[(PaginatedList[OrganizationPackage] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[OrganizationPackage](
      "operation-request-line/get-organization-package",
      "48795",
      "GET /orgs/a%20b/packages/npm/%40org%2Fmy%20pkg%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[OrganizationPackageOrError]
      =>
        GetOrganizationPackage._apply_at(
          base_url, "a b", NpmPackage, "@org/my pkg#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/create-repository-dispatch",
      "48880",
      "POST /repos/a%2Fb/r%20x/dispatches HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        CreateRepositoryDispatch._apply_at(
          base_url, "a/b", "r x", "build", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/create-repository-dispatch-oo",
      "48881",
      "POST /mock/dispatches HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.create_dispatch("build")
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowDispatch](
      "operation-request-line/dispatch-workflow",
      "48780",
      "POST /repos/a%2Fb/x%20y/actions/workflows/a%2Fb%20%23.yml/dispatches " +
        "HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowDispatchOrError]
      =>
        DispatchWorkflow._apply_at(
          base_url, "a/b", "x y", "a/b #.yml", "main", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[WorkflowDispatch](
      "operation-request-line/dispatch-workflow-oo",
      "48781",
      "POST /mock/actions/workflows/65516903/dispatches HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[WorkflowDispatchOrError]
      =>
        try
          _WorkflowDispatchTests.repo(base_url, creds)?.dispatch_workflow(
            "65516903", "tag")
        else
          Promise[WorkflowDispatchOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[CommitComparison](
      "operation-request-line/compare-commits",
      "48640",
      "GET /repos/a%2Fb/x%20y/compare/f%2F1...u%3Afeature%3F%23" +
        "?page=1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitComparisonOrError]
      =>
        CompareCommits._apply_at(
          base_url, "a/b", "x y", "f/1", "u:feature?#", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[CommitComparison](
      "operation-request-line/compare-commits-oo",
      "48641",
      "GET /mock/b%2F1...h%2F2?per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitComparisonOrError]
      =>
        try
          let template: String = base_url + "/mock/{base}...{head}"
          let repo = _ComparisonFixture.repo(template, creds)?
          repo.compare_commits("b/1", "h/2", MakePerPage(7) as PerPage)
        else
          Promise[CommitComparisonOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))

    test(_TestOperationRequestLine[CommitComparison](
      "operation-request-line/compare-commits/size",
      "48643",
      "GET /repos/o/r/compare/a...b?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitComparisonOrError]
      =>
        try
          let size = MakePerPage(9) as PerPage
          CompareCommits._apply_at(base_url, "o", "r", "a", "b", creds, size)
        else
          Promise[CommitComparisonOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestOperationRequestLine[CommitComparison](
      "operation-request-line/compare-commits-oo/default",
      "48644",
      "GET /mock/a...b?page=1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[CommitComparisonOrError]
      =>
        try
          let template: String = base_url + "/mock/{base}...{head}"
          _ComparisonFixture.repo(template, creds)?.compare_commits("a", "b")
        else
          Promise[CommitComparisonOrError] .> apply(req.ConversionFailed)
        end
      } val))

    test(_TestOperationRequestLine[Commit](
      "operation-request-line/get-commit",
      "48200",
      "GET /repos/o/r/commits/abc HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CommitOrError] =>
        GetCommit._apply_at(base_url, "o", "r", "abc", creds)
      } val))

    test(_TestOperationRequestLine[Gist](
      "operation-request-line/get-gist",
      "48201",
      "GET /gists/g HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        GetGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/create-gist",
      "48202",
      "POST /gists HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        CreateGist._apply_at(base_url, [("f.txt", "c")], creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/update-gist",
      "48203",
      "PATCH /gists/g HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        UpdateGist._apply_at(
          base_url,
          "g",
          [("f.txt", GistFileEdit("c"))],
          creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-gist",
      "48204",
      "DELETE /gists/g HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-user-gists",
      "48205",
      "GET /gists HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetUserGists._apply_at(base_url, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-public-gists",
      "48206",
      "GET /gists/public HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetPublicGists._apply_at(base_url, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-starred-gists",
      "48207",
      "GET /gists/starred HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetStarredGists._apply_at(base_url, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-username-gists",
      "48208",
      "GET /users/u/gists HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetUsernameGists._apply_at(base_url, "u", creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/get-gist-revision",
      "48209",
      "GET /gists/g/abc HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        GetGistRevision._apply_at(base_url, "g", "abc", creds)
      } val))
    test(_TestOperationRequestLine[Gist](
      "operation-request-line/fork-gist",
      "48210",
      "POST /gists/g/forks HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GistOrError] =>
        ForkGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Gist]](
      "operation-request-line/get-gist-forks",
      "48211",
      "GET /gists/g/forks HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Gist] | req.RequestError)]
      =>
        GetGistForks._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[GistCommit]](
      "operation-request-line/get-gist-commits",
      "48212",
      "GET /gists/g/commits HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[GistCommit] | req.RequestError)]
      =>
        GetGistCommits._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/star-gist",
      "48213",
      "PUT /gists/g/star HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        StarGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/unstar-gist",
      "48214",
      "DELETE /gists/g/star HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        UnstarGist._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-gist-star",
      "48215",
      "GET /gists/g/star HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckGistStar._apply_at(base_url, "g", creds)
      } val))

    test(_TestOperationRequestLine[GistComment](
      "operation-request-line/get-gist-comment",
      "48216",
      "GET /gists/g/comments/5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        GetGistComment._apply_at(base_url, "g", 5, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[GistComment]](
      "operation-request-line/get-gist-comments",
      "48217",
      "GET /gists/g/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[GistComment] | req.RequestError)]
      =>
        GetGistComments._apply_at(base_url, "g", creds)
      } val))
    test(_TestOperationRequestLine[GistComment](
      "operation-request-line/create-gist-comment",
      "48218",
      "POST /gists/g/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        CreateGistComment._apply_at(base_url, "g", "c", creds)
      } val))
    test(_TestOperationRequestLine[GistComment](
      "operation-request-line/update-gist-comment",
      "48219",
      "PATCH /gists/g/comments/5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GistCommentOrError]
      =>
        UpdateGistComment._apply_at(base_url, "g", 5, "c", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-gist-comment",
      "48220",
      "DELETE /gists/g/comments/5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteGistComment._apply_at(base_url, "g", 5, creds)
      } val))

    test(_TestOperationRequestLine[Issue](
      "operation-request-line/create-issue",
      "48309",
      "POST /repos/a%2Fb/r%20s/issues HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        CreateIssue._apply_at(base_url, "a/b", "r s", "title", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/update-issue",
      "48310",
      "PATCH /repos/a%2Fb/r%20s/issues/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        UpdateIssue._apply_at(base_url, "a/b", "r s", 42, creds, "title")
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/get-issue",
      "48221",
      "GET /repos/o/r/issues/7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        GetIssue._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/get-parent-issue",
      "52700",
      "GET /repos/a%2Fb/r%20x/issues/12345678901/parent HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        GetParentIssue._apply_at(base_url, "a/b", "r x", 12345678901, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/get-parent-issue-oo",
      "52701",
      "GET /custom/issues/42/parent HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_parent_issue()
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-issue-blockers",
      "52800",
      "GET /repos/a%2Fb/r%20x/issues/12345678901" +
        "/dependencies/blocked_by HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetIssueBlockers._apply_at(base_url, "a/b", "r x", 12345678901, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-issue-blockers/size",
      "52801",
      "GET /repos/a%2Fb/r%20x/issues/12345678901" +
        "/dependencies/blocked_by?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetIssueBlockers._apply_at(
            base_url, "a/b", "r x", 12345678901, creds, size)
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-issue-blockers-oo",
      "52802",
      "GET /custom/issues/42/dependencies/blocked_by HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_blockers()
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-issue-blockers-oo/size",
      "52803",
      "GET /custom/issues/42/dependencies/blocked_by?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_blockers(size)
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-blocked-issues",
      "52900",
      "GET /repos/a%2Fb/r%20x/issues/12345678901" +
        "/dependencies/blocking HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetBlockedIssues._apply_at(base_url, "a/b", "r x", 12345678901, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-blocked-issues/size",
      "52901",
      "GET /repos/a%2Fb/r%20x/issues/12345678901" +
        "/dependencies/blocking?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetBlockedIssues._apply_at(
            base_url, "a/b", "r x", 12345678901, creds, size)
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-blocked-issues-oo",
      "52902",
      "GET /custom/issues/42/dependencies/blocking HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_blocked_issues()
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-blocked-issues-oo/size",
      "52903",
      "GET /custom/issues/42/dependencies/blocking?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_blocked_issues(size)
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-issue-events",
      "54300",
      "GET /repos/a%2Fb/r%20x/issues/12345678901/events HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        GetIssueEvents._apply_at(base_url, "a/b", "r x", 12345678901, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-issue-events/size",
      "54301",
      "GET /repos/a%2Fb/r%20x/issues/12345678901/events" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetIssueEvents._apply_at(
            base_url, "a/b", "r x", 12345678901, creds, size)
        else
          Promise[(PaginatedList[IssueEvent] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-issue-events-oo",
      "54302",
      "GET /custom/events HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        try
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_events()
        else
          Promise[(PaginatedList[IssueEvent] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-issue-events-oo/size",
      "54303",
      "GET /custom/events?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_events(size)
        else
          Promise[(PaginatedList[IssueEvent] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-repository-issue-events",
      "54400",
      "GET /repos/a%2Fb/r%20x/issues/events HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        GetRepositoryIssueEvents._apply_at(base_url, "a/b", "r x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-repository-issue-events/size",
      "54401",
      "GET /repos/a%2Fb/r%20x/issues/events?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryIssueEvents._apply_at(
            base_url, "a/b", "r x", creds, size)
        else
          Promise[(PaginatedList[IssueEvent] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-repository-issue-events-oo",
      "54402",
      "GET /mock/issues/events HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_issue_events()
        else
          Promise[(PaginatedList[IssueEvent] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueEvent]](
      "operation-request-line/get-repository-issue-events-oo/size",
      "54403",
      "GET /mock/issues/events?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueEvent] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_issue_events(size)
        else
          Promise[(PaginatedList[IssueEvent] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueFieldValue]](
      "operation-request-line/get-issue-field-values",
      "53900",
      "GET /repos/a%2Fb/r%20x/issues/12345678901/issue-field-values HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
      =>
        GetIssueFieldValues._apply_at(
          base_url, "a/b", "r x", 12345678901, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueFieldValue]](
      "operation-request-line/get-issue-field-values/size",
      "53901",
      "GET /repos/a%2Fb/r%20x/issues/12345678901/issue-field-values" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetIssueFieldValues._apply_at(
            base_url, "a/b", "r x", 12345678901, creds, size)
        else
          Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueFieldValue]](
      "operation-request-line/get-issue-field-values-oo",
      "53902",
      "GET /custom/issues/42/issue-field-values HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
      =>
        try
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_field_values()
        else
          Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueFieldValue]](
      "operation-request-line/get-issue-field-values-oo/size",
      "53903",
      "GET /custom/issues/42/issue-field-values?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_field_values(size)
        else
          Promise[(PaginatedList[IssueFieldValue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-sub-issues",
      "52600",
      "GET /repos/a%2Fb/r%20x/issues/12345678901/sub_issues HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetSubIssues._apply_at(base_url, "a/b", "r x", 12345678901, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-sub-issues/size",
      "52601",
      "GET /repos/a%2Fb/r%20x/issues/12345678901/sub_issues" +
        "?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetSubIssues._apply_at(
            base_url, "a/b", "r x", 12345678901, creds, size)
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-sub-issues-oo",
      "52602",
      "GET /custom/issues/42/sub_issues HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_sub_issues()
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-sub-issues-oo/size",
      "52603",
      "GET /custom/issues/42/sub_issues?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          let issue = _IssueAssigneeTests.issue(base_url + "/custom", creds)?
          issue.get_sub_issues(size)
        else
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-repository-issues/default-query",
      "48222",
      "GET /repos/o/r/issues?state=open&sort=created&direction=desc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        GetRepositoryIssues._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Issue]](
      "operation-request-line/get-repository-issues/all-arguments",
      "48223",
      "GET /repos/o/r/issues?state=closed&sort=comments&direction=asc" +
        "&labels=bug%2Chelp%20wanted" +
        "&since=2024-01-01T00%3A00%3A00Z&per_page=50 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Issue] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(50)
        | let per_page: PerPage =>
          GetRepositoryIssues._apply_at(
            base_url,
            "o",
            "r",
            creds,
            "bug,help wanted",
            StateClosed,
            SortByComments,
            SortAscending,
            "2024-01-01T00:00:00Z",
            per_page)
        | let _: ct.ValidationFailure =>
          // MakePerPage(50) cannot fail; this arm only satisfies the match.
          Promise[(PaginatedList[Issue] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(50) failed"))
        end
      } val))

    test(_TestOperationRequestLine[IssueComment](
      "operation-request-line/get-issue-comment",
      "48288",
      "GET /repos/a%2Fb/r%20s/issues/comments/83 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueCommentOrError]
      =>
        GetIssueComment._apply_at(base_url, "a/b", "r s", 83, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[IssueComment](
      "operation-request-line/update-issue-comment",
      "48289",
      "PATCH /repos/a%2Fb/r%20s/issues/comments/83 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueCommentOrError]
      =>
        UpdateIssueComment._apply_at(base_url, "a/b", "r s", 83, "new", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-issue-comment",
      "48290",
      "DELETE /repos/a%2Fb/r%20s/issues/comments/83 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteIssueComment._apply_at(base_url, "a/b", "r s", 83, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueComment]](
      "operation-request-line/get-repository-issue-comments",
      "48291",
      "GET /repos/o/r/issues/comments?sort=created&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        GetRepositoryIssueComments._apply_at(base_url, "o", "r", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueComment]](
      "operation-request-line/get-repository-issue-comments/all",
      "48292",
      "GET /repos/o/r/issues/comments?sort=updated&direction=desc" +
        "&since=2024-01-02T00%3A00%3A00%2B03%3A00&per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryIssueComments._apply_at(
            base_url,
            "o",
            "r",
            creds,
            SortByUpdated,
            SortDescending,
            "2024-01-02T00:00:00+03:00",
            size)
        else
          Promise[(PaginatedList[IssueComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid comment test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueComment]](
      "operation-request-line/get-repository-issue-comments/since",
      "48298",
      "GET /repos/o/r/issues/comments?sort=created&direction=asc" +
        "&since=2024-01-02T00%3A00%3A00Z HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        GetRepositoryIssueComments._apply_at(
          base_url, "o", "r", creds where since = "2024-01-02T00:00:00Z")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueComment]](
      "operation-request-line/get-repository-issue-comments/per-page",
      "48299",
      "GET /repos/o/r/issues/comments?sort=created&direction=asc" +
        "&per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetRepositoryIssueComments._apply_at(
            base_url, "o", "r", creds where per_page = size)
        else
          Promise[(PaginatedList[IssueComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid comment test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueComment]](
      "operation-request-line/get-repository-issue-comments-oo",
      "48293",
      "GET /comments?sort=created&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        try
          let repo = _CommentTestRepository(base_url, creds)?
          repo.get_issue_comments()
        else
          Promise[(PaginatedList[IssueComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid comment test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[IssueComment]](
      "operation-request-line/get-repository-issue-comments-oo/all",
      "48294",
      "GET /comments?sort=updated&direction=desc" +
        "&since=2024-01-02T00%3A00%3A00%2B03%3A00&per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        try
          let repo = _CommentTestRepository(base_url, creds)?
          let size = MakePerPage(9) as PerPage
          repo.get_issue_comments(
            SortByUpdated,
            SortDescending,
            "2024-01-02T00:00:00+03:00",
            size)
        else
          Promise[(PaginatedList[IssueComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid comment test fixture"))
        end
      } val where authenticated = true))

    test(_TestOperationRequestLine[IssueComment](
      "operation-request-line/create-issue-comment",
      "48224",
      "POST /repos/o/r/issues/7/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueCommentOrError]
      =>
        CreateIssueComment._apply_at(base_url, "o", "r", 7, "c", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[IssueComment]](
      "operation-request-line/get-issue-comments",
      "48225",
      "GET /repos/o/r/issues/7/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[IssueComment] | req.RequestError)]
      =>
        GetIssueComments._apply_at(base_url, "o", "r", 7, creds)
      } val))

    test(_TestOperationRequestLine[Label](
      "operation-request-line/create-label",
      "48226",
      "POST /repos/o/r/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        CreateLabel._apply_at(base_url, "o", "r", "bug", creds)
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-label",
      "48227",
      "DELETE /repos/o/r/labels/bug HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteLabel._apply_at(base_url, "o", "r", "bug", creds)
      } val))

    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-repository-pull-requests",
      "48300",
      "GET /repos/a%2Fb/r%20s/pulls?state=open&sort=created" +
        "&direction=desc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        GetRepositoryPullRequests._apply_at(base_url, "a/b", "r s", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-repository-pull-requests/head",
      "48301",
      "GET /repos/a%2Fb/r%20s/pulls?state=closed&sort=updated" +
        "&direction=desc&head=user%3Aa%2Fb HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        GetRepositoryPullRequests._apply_at(
          base_url, "a/b", "r s", creds where
          state = StateClosed, head = "user:a/b", sort = SortByUpdated)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-repository-pull-requests/base",
      "48302",
      "GET /repos/a%2Fb/r%20s/pulls?state=all&sort=popularity" +
        "&direction=asc&base=x%26y HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        GetRepositoryPullRequests._apply_at(
          base_url, "a/b", "r s", creds where
          state = StateAll,
          base = "x&y",
          sort = SortByPopularity,
          direction = SortAscending)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-repository-pull-requests/per-page",
      "48303",
      "GET /repos/a%2Fb/r%20s/pulls?state=open&sort=long-running" +
        "&direction=desc&per_page=8 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          let size = MakePerPage(8) as PerPage
          GetRepositoryPullRequests._apply_at(
            base_url, "a/b", "r s", creds where
            sort = SortByLongRunning, per_page = size)
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-repository-pull-requests/all",
      "48304",
      "GET /repos/a%2Fb/r%20s/pulls?state=closed&sort=updated" +
        "&direction=asc&head=u%3Ax&base=y&per_page=8 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          let size = MakePerPage(8) as PerPage
          GetRepositoryPullRequests._apply_at(
            base_url,
            "a/b",
            "r s",
            creds,
            StateClosed,
            "u:x",
            "y",
            SortByUpdated,
            SortAscending,
            size)
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-repository-pull-requests-oo",
      "48305",
      "GET /custom?state=open&sort=created&direction=desc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          let repo = _PullListRepository(base_url, creds)?
          repo.get_pull_requests()
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-repository-pull-requests-oo/all",
      "48306",
      "GET /custom?state=all&sort=popularity" +
        "&direction=asc&head=u%3Ax&base=y&per_page=8 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          let repo = _PullListRepository(base_url, creds)?
          let size = MakePerPage(8) as PerPage
          repo.get_pull_requests(
            StateAll, "u:x", "y", SortByPopularity, SortAscending, size)
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/create-pull-request",
      "48324",
      "POST /repos/a%2Fb/r%20s/pulls HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        CreatePullRequest._apply_at(
          base_url, "a/b", "r s", "title", "fix", "main", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/update-pull-request",
      "48325",
      "PATCH /repos/a%2Fb/r%20s/pulls/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        UpdatePullRequest._apply_at(base_url, "a/b", "r s", 42, creds, "title")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/get-pull-request",
      "48228",
      "GET /repos/o/r/pulls/7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        GetPullRequest._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[PullRequestFile]](
      "operation-request-line/get-pull-request-files",
      "48229",
      "GET /repos/o/r/pulls/7/files HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestFile] | req.RequestError)]
      =>
        GetPullRequestFiles._apply_at(base_url, "o", "r", 7, creds)
      } val))

    test(_TestOperationRequestLine[Release](
      "operation-request-line/get-latest-release",
      "48277",
      "GET /repos/a%2Fb/x%20y/releases/latest HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        GetLatestRelease._apply_at(base_url, "a/b", "x y", creds)
      } val))
    test(_TestOperationRequestLine[Release](
      "operation-request-line/get-latest-release-oo",
      "48278",
      "GET /mock/releases/latest HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        try
          let repo = _ReleaseTestRepository(base_url, creds)?
          repo.get_latest_release()
        else
          Promise[ReleaseOrError]
            .> apply(req.InvalidURL("Invalid release test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Release](
      "operation-request-line/get-release-by-tag",
      "48279",
      "GET /repos/a%2Fb/x%20y/releases/tags/v1%2Fx%20%231 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        GetReleaseByTag._apply_at(base_url, "a/b", "x y", "v1/x #1", creds)
      } val))
    test(_TestOperationRequestLine[Release](
      "operation-request-line/get-release-by-tag-oo",
      "48280",
      "GET /mock/releases/tags/v1%2Fx%20%231 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        try
          let repo = _ReleaseTestRepository(base_url, creds)?
          repo.get_release_by_tag("v1/x #1")
        else
          Promise[ReleaseOrError]
            .> apply(req.InvalidURL("Invalid release test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Release](
      "operation-request-line/get-release",
      "48281",
      "GET /repos/a%2Fb/x%20y/releases/123 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        GetRelease._apply_at(base_url, "a/b", "x y", 123, creds)
      } val))
    test(_TestOperationRequestLine[Release](
      "operation-request-line/get-release-oo",
      "48282",
      "GET /mock/releases/123 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        try
          let repo = _ReleaseTestRepository(base_url, creds)?
          repo.get_release(123)
        else
          Promise[ReleaseOrError]
            .> apply(req.InvalidURL("Invalid release test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[Release]](
      "operation-request-line/get-repository-releases",
      "48283",
      "GET /repos/a%2Fb/x%20y/releases?per_page=17 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Release] | req.RequestError)]
      =>
        try
          let size = MakePerPage(17) as PerPage
          GetRepositoryReleases._apply_at(base_url, "a/b", "x y", creds, size)
        else
          Promise[(PaginatedList[Release] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid release test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[Release]](
      "operation-request-line/get-repository-releases-oo",
      "48284",
      "GET /mock/releases?per_page=17 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Release] | req.RequestError)]
      =>
        try
          let repo = _ReleaseTestRepository(base_url, creds)?
          let size = MakePerPage(17) as PerPage
          repo.get_releases(size)
        else
          Promise[(PaginatedList[Release] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid release test fixture"))
        end
      } val))

    test(_TestOperationRequestLine[PaginatedList[Release]](
      "operation-request-line/get-repository-releases/default-size",
      "48287",
      "GET /repos/o/r/releases HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Release] | req.RequestError)]
      =>
        GetRepositoryReleases._apply_at(base_url, "o", "r", creds)
      } val))

    test(_TestOperationRequestLine[GeneratedReleaseNotes](
      "operation-request-line/generate-release-notes",
      "50400",
      "POST /repos/a%2Fb/r%20x/releases/generate-notes HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[GeneratedReleaseNotesOrError]
      =>
        GenerateReleaseNotes._apply_at(base, "a/b", "r x", "v1", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GeneratedReleaseNotes](
      "operation-request-line/generate-release-notes-oo",
      "50401",
      "POST /mock/releases/generate-notes HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[GeneratedReleaseNotesOrError]
      =>
        try
          let repo = _ReleaseTestRepository(base, creds)?
          repo.generate_release_notes("v1")
        else
          Promise[GeneratedReleaseNotesOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Release](
      "operation-request-line/create-release",
      "48230",
      "POST /repos/o/r/releases HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        CreateRelease._apply_at(base_url, "o", "r", "v1", "n", "b", creds)
      } val))
    test(_TestOperationRequestLine[Release](
      "operation-request-line/update-release",
      "48341",
      "PATCH /repos/a%2Fb/x%20y/releases/123 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[ReleaseOrError] =>
        UpdateRelease._apply_at(
          base_url, "a/b", "x y", 123, creds where name = "n")
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-release",
      "48342",
      "DELETE /repos/a%2Fb/x%20y/releases/123 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteRelease._apply_at(base_url, "a/b", "x y", 123, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Asset]](
      "operation-request-line/get-release-assets",
      "48354",
      "GET /repos/a%2Fb/x%20y/releases/123/assets?per_page=11 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Asset] | req.RequestError)]
      =>
        try
          let size = MakePerPage(11) as PerPage
          GetReleaseAssets._apply_at(base_url, "a/b", "x y", 123, creds, size)
        else
          Promise[(PaginatedList[Asset] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid release asset test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Asset]](
      "operation-request-line/get-release-assets/default-size",
      "48355",
      "GET /repos/o/r/releases/123/assets HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Asset] | req.RequestError)]
      =>
        GetReleaseAssets._apply_at(base_url, "o", "r", 123, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Asset]](
      "operation-request-line/get-release-assets-oo",
      "48356",
      "GET /mock/assets?per_page=11 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Asset] | req.RequestError)]
      =>
        try
          let data =
            _TestReleaseJSON("x")
              .update("assets_url", base_url + "/mock/assets")
          let release = ReleaseJSONConverter(JSONNav(data), creds)?
          let size = MakePerPage(11) as PerPage
          release.get_assets(size)
        else
          Promise[(PaginatedList[Asset] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid release asset test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Asset]](
      "operation-request-line/get-release-assets-oo/default-size",
      "48357",
      "GET /mock/assets HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Asset] | req.RequestError)]
      =>
        try
          let data =
            _TestReleaseJSON("x")
              .update("assets_url", base_url + "/mock/assets")
          let release = ReleaseJSONConverter(JSONNav(data), creds)?
          release.get_assets()
        else
          Promise[(PaginatedList[Asset] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid release asset test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Asset](
      "operation-request-line/get-release-asset",
      "48358",
      "GET /repos/a%2Fb/x%20y/releases/assets/456 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        GetReleaseAsset._apply_at(base_url, "a/b", "x y", 456, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Asset](
      "operation-request-line/get-release-asset-oo",
      "48359",
      "GET /mock/releases/assets/456 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        try
          let repo = _ReleaseTestRepository(base_url, creds)?
          repo.get_release_asset(456)
        else
          Promise[AssetOrError]
            .> apply(req.InvalidURL("Invalid release asset test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Asset](
      "operation-request-line/upload-release-asset",
      "48770",
      "POST /repos/a%2Fb/x%20y/releases/5/assets?name=a%2Bb%20%23%3F" +
        "&label=x%26y%3Dz HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        UploadReleaseAsset._apply_at(
          base_url, "a/b", "x y", 5, "a+b #?", [U8(1)], creds, "x&y=z")
      } val where authenticated = true))
    test(_TestOperationRequestLine[Asset](
      "operation-request-line/upload-release-asset-oo",
      "48771",
      "POST /mock/releases/5/assets?name=x%2Fy%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        try
          _UploadAssetTests.release(base_url, creds)?
            .upload_asset("x/y%", [U8(1)])
        else
          Promise[AssetOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Asset](
      "operation-request-line/update-release-asset",
      "48360",
      "PATCH /repos/a%2Fb/x%20y/releases/assets/456 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[AssetOrError] =>
        UpdateReleaseAsset._apply_at(
          base_url, "a/b", "x y", 456, creds where name = "a.tar.gz")
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-release-asset",
      "48361",
      "DELETE /repos/a%2Fb/x%20y/releases/assets/456 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteReleaseAsset._apply_at(base_url, "a/b", "x y", 456, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-repository-labels/per-page",
      "48370",
      "GET /repos/a%2Fb/x%20y/labels?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          let size = MakePerPage(13) as PerPage
          GetRepositoryLabels._apply_at(base_url, "a/b", "x y", creds, size)
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-repository-labels-oo",
      "48371",
      "GET /mock/labels?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          let repo = _LabelTestRepository(base_url, creds)?
          let size = MakePerPage(13) as PerPage
          repo.get_labels(size)
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-repository-labels-oo/default-size",
      "48372",
      "GET /mock/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          let repo = _LabelTestRepository(base_url, creds)?
          repo.get_labels()
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Label](
      "operation-request-line/get-label",
      "48373",
      "GET /repos/a%2Fb/x%20y/labels/bug%20%2F%20p1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        GetLabel._apply_at(base_url, "a/b", "x y", "bug / p1", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Label](
      "operation-request-line/get-label-oo",
      "48374",
      "GET /mock/labels/bug%20%2F%20p1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        try
          let repo = _LabelTestRepository(base_url, creds)?
          repo.get_label("bug / p1")
        else
          Promise[LabelOrError]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-label-oo",
      "48391",
      "DELETE /mock/labels/bug%20%2F%20p1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          let repo = _LabelTestRepository(base_url, creds)?
          repo.delete_label("bug / p1")
        else
          Promise[req.DeletedOrError]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Label](
      "operation-request-line/update-label",
      "48375",
      "PATCH /repos/a%2Fb/x%20y/labels/bug%20%2F%20p1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[LabelOrError] =>
        UpdateLabel._apply_at(
          base_url, "a/b", "x y", "bug / p1", creds where color = "00ff00")
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-issue-labels",
      "48376",
      "GET /repos/a%2Fb/x%20y/issues/7/labels?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          let size = MakePerPage(9) as PerPage
          GetIssueLabels._apply_at(base_url, "a/b", "x y", 7, creds, size)
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-issue-labels/default-size",
      "48377",
      "GET /repos/o/r/issues/7/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetIssueLabels._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-issue-labels-oo",
      "48378",
      "GET /mock/issue-labels?per_page=9 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          let issue = _LabelTestIssue(base_url, creds)?
          let size = MakePerPage(9) as PerPage
          issue.get_labels(size)
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-issue-labels-oo/default-size",
      "48379",
      "GET /mock/issue-labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          let issue = _LabelTestIssue(base_url, creds)?
          issue.get_labels()
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid label test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/remove-all-issue-labels",
      "48380",
      "DELETE /repos/a%2Fb/x%20y/issues/7/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        RemoveAllIssueLabels._apply_at(base_url, "a/b", "x y", 7, creds)
      } val where authenticated = true))

    test(_TestOperationRequestLine[User](
      "operation-request-line/get-user",
      "48266",
      "GET /users/a%2Fb HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[UserOrError] =>
        GetUser._apply_at(base_url, "a/b", creds)
      } val))
    test(_TestOperationRequestLine[User](
      "operation-request-line/get-user-by-id",
      "48267",
      "GET /user/583231 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[UserOrError] =>
        GetUserByID._apply_at(base_url, 583231, creds)
      } val))
    test(_TestOperationRequestLine[User](
      "operation-request-line/get-authenticated-user",
      "48268",
      "GET /user HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[UserOrError] =>
        GetAuthenticatedUser._apply_at(base_url, creds)
      } val))

    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-user-followers",
      "48270",
      "GET /users/a%2Fb/followers?per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(7)
        | let size: PerPage =>
          GetUserFollowers._apply_at(base_url, "a/b", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(7) failed"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-user-following",
      "48271",
      "GET /users/a%2Fb/following HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        GetUserFollowing._apply_at(base_url, "a/b", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-authenticated-user-followers",
      "48272",
      "GET /user/followers HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        GetAuthenticatedUserFollowers._apply_at(base_url, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-authenticated-user-following",
      "48273",
      "GET /user/following?per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(7)
        | let size: PerPage =>
          GetAuthenticatedUserFollowing._apply_at(base_url, creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(7) failed"))
        end
      } val where authenticated = true))

    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-user-following/per-page",
      "48275",
      "GET /users/a%2Fb/following?per_page=19 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(19)
        | let size: PerPage =>
          GetUserFollowing._apply_at(base_url, "a/b", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(19) failed"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-authenticated-user-followers/per-page",
      "48276",
      "GET /user/followers?per_page=19 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(19)
        | let size: PerPage =>
          GetAuthenticatedUserFollowers._apply_at(base_url, creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(19) failed"))
        end
      } val where authenticated = true))

    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-organization-repositories/per-page",
      "48400",
      "GET /orgs/a%2Fb/repos?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetOrganizationRepositories._apply_at(base_url, "a/b", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-repositories",
      "48401",
      "GET /users/a%2Fb/repos?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetUserRepositories._apply_at(base_url, "a/b", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-repositories/default-size",
      "48402",
      "GET /users/octocat/repos HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetUserRepositories._apply_at(base_url, "octocat", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-repositories-oo",
      "48403",
      "GET /users/a%2Fb/repos?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let data = _TestUserJSON("x").update("login", "a/b")
          let user = UserJSONConverter(JSONNav(data), creds)?
          let size = MakePerPage(13) as PerPage
          user._get_repos_at(base_url, size)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid user test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-repositories-oo/default-size",
      "48419",
      "GET /users/a%2Fb/repos HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let data = _TestUserJSON("x").update("login", "a/b")
          let user = UserJSONConverter(JSONNav(data), creds)?
          user._get_repos_at(base_url)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid user test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-authenticated-user-repositories",
      "48404",
      "GET /user/repos?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetAuthenticatedUserRepositories._apply_at(base_url, creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-authenticated-user-repositories/default-size",
      "48405",
      "GET /user/repos HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetAuthenticatedUserRepositories._apply_at(base_url, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-repository-forks",
      "48406",
      "GET /repos/a%2Fb/x%20y/forks?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetRepositoryForks._apply_at(base_url, "a/b", "x y", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-repository-forks/default-size",
      "48407",
      "GET /repos/o/r/forks HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetRepositoryForks._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-repository-forks-oo",
      "48408",
      "GET /mock/forks?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let repo = _RepoListTestRepository(base_url, creds)?
          let size = MakePerPage(13) as PerPage
          repo.get_forks(size)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-repository-forks-oo/default-size",
      "48409",
      "GET /mock/forks HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let repo = _RepoListTestRepository(base_url, creds)?
          repo.get_forks()
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[Contributor]](
      "operation-request-line/get-repository-contributors",
      "50000",
      "GET /repos/a%2Fb/x%20y/contributors HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        GetRepositoryContributors._apply_at(base, "a/b", "x y", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Contributor]](
      "operation-request-line/get-repository-contributors-oo",
      "50001",
      "GET /mock HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        try
          let repo = _ContributorTests.repo(base, creds)?
          repo.get_contributors()
        else
          Promise[(PaginatedList[Contributor] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Contributor]](
      "operation-request-line/get-repository-contributors/anonymous",
      "50002",
      "GET /repos/a%2Fb/x%20y/contributors?anon=1 HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        GetRepositoryContributors._apply_at(base, "a/b", "x y", creds, true)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Contributor]](
      "operation-request-line/get-repository-contributors-oo/size",
      "50003",
      "GET /mock?per_page=13 HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        try
          let size = MakePerPage(13) as PerPage
          let repo = _ContributorTests.repo(base, creds)?
          repo.get_contributors(where per_page = size)
        else
          Promise[(PaginatedList[Contributor] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Contributor]](
      "operation-request-line/get-repository-contributors/both",
      "50004",
      "GET /repos/a%2Fb/x%20y/contributors?anon=1&per_page=13 HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        try
          let size = MakePerPage(13) as PerPage
          GetRepositoryContributors._apply_at(
            base, "a/b", "x y", creds, true, size)
        else
          Promise[(PaginatedList[Contributor] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Contributor]](
      "operation-request-line/get-repository-contributors-oo/both",
      "50005",
      "GET /mock?anon=1&per_page=13 HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Contributor] | req.RequestError)]
      =>
        try
          let size = MakePerPage(13) as PerPage
          let repo = _ContributorTests.repo(base, creds)?
          repo.get_contributors(true, size)
        else
          Promise[(PaginatedList[Contributor] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-repository-assignees",
      "48410",
      "GET /repos/a%2Fb/x%20y/assignees?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetRepositoryAssignees._apply_at(
            base_url, "a/b", "x y", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-repository-assignees/default-size",
      "48411",
      "GET /repos/o/r/assignees HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        GetRepositoryAssignees._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-repository-assignees-oo",
      "48412",
      "GET /mock/assignees?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        try
          let repo = _RepoListTestRepository(base_url, creds)?
          let size = MakePerPage(13) as PerPage
          repo.get_assignees(size)
        else
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[User]](
      "operation-request-line/get-repository-assignees-oo/default-size",
      "48413",
      "GET /mock/assignees HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[User] | req.RequestError)]
      =>
        try
          let repo = _RepoListTestRepository(base_url, creds)?
          repo.get_assignees()
        else
          Promise[(PaginatedList[User] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-repository-assignee",
      "48414",
      "GET /repos/a%2Fb/x%20y/assignees/u%20s HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckRepositoryAssignee._apply_at(
          base_url, "a/b", "x y", "u s", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-repository-assignee-oo",
      "48415",
      "GET /mock/assignees/a%2Fb HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          let repo = _RepoListTestRepository(base_url, creds)?
          repo.can_assign("a/b")
        else
          Promise[req.BoolOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-pull-request-merged",
      "48433",
      "GET /repos/a%20b/c%2Fd/pulls/42/merge HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckPullRequestMerged._apply_at(base_url, "a b", "c/d", 42, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-pull-request-merged-oo",
      "48434",
      "GET /repos/octo/repo/pulls/42/merge HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          let json =
            _TestPullRequestJSON("x").update(
              "url", base_url + "/repos/octo/repo/pulls/42")
          PullRequestJSONConverter(JSONNav(json), creds)?.is_merged()
        else
          Promise[req.BoolOrError]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-commit-pull-requests",
      "48435",
      "GET /repos/a%20b/c%2Fd/commits/dead%2Fbeef/pulls?per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(5)
        | let size: PerPage =>
          GetCommitPullRequests._apply_at(
            base_url, "a b", "c/d", "dead/beef", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid PerPage test value"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-commit-pull-requests/default-size",
      "48436",
      "GET /repos/octo/repo/commits/abc123/pulls HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        GetCommitPullRequests._apply_at(
          base_url, "octo", "repo", "abc123", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-commit-pull-requests-oo",
      "48437",
      "GET /repos/octo/repo/commits/abc123/pulls?per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          let json =
            _TestCommitJSON("x").update(
              "url", base_url + "/repos/octo/repo/commits/abc123")
          let commit = CommitJSONConverter(JSONNav(json), "", creds)?
          match \exhaustive\ MakePerPage(7)
          | let size: PerPage => commit.get_pull_requests(size)
          | let _: ct.ValidationFailure =>
            Promise[(PaginatedList[PullRequest] | req.RequestError)]
              .> apply(req.InvalidURL("Invalid PerPage test value"))
          end
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid commit test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/get-commit-pull-requests-oo/default-size",
      "48438",
      "GET /repos/octo/repo/commits/abc123/pulls HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          let json =
            _TestCommitJSON("x").update(
              "url", base_url + "/repos/octo/repo/commits/abc123")
          CommitJSONConverter(JSONNav(json), "", creds)?.get_pull_requests()
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid commit test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Branch]](
      "operation-request-line/get-repository-branches",
      "48451",
      "GET /repos/a%20b/c%2Fd/branches?per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(5)
        | let size: PerPage =>
          GetRepositoryBranches._apply_at(base_url, "a b", "c/d", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Branch] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid PerPage test value"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Branch]](
      "operation-request-line/get-repository-branches/default-size",
      "48452",
      "GET /repos/octo/repo/branches HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        GetRepositoryBranches._apply_at(base_url, "octo", "repo", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Branch]](
      "operation-request-line/get-repository-branches-oo",
      "48453",
      "GET /mock/branches?per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        try
          let json =
            _TestRepositoryJSON("x").update(
              "branches_url", base_url + "/mock/branches{/branch}")
          let repo = RepositoryJSONConverter(JSONNav(json), creds)?
          match \exhaustive\ MakePerPage(7)
          | let size: PerPage => repo.get_branches(size)
          | let _: ct.ValidationFailure =>
            Promise[(PaginatedList[Branch] | req.RequestError)]
              .> apply(req.InvalidURL("Invalid PerPage test value"))
          end
        else
          Promise[(PaginatedList[Branch] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Branch]](
      "operation-request-line/get-repository-branches-oo/default-size",
      "48454",
      "GET /mock/branches HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Branch] | req.RequestError)]
      =>
        try
          let json =
            _TestRepositoryJSON("x").update(
              "branches_url", base_url + "/mock/branches{/branch}")
          RepositoryJSONConverter(JSONNav(json), creds)?.get_branches()
        else
          Promise[(PaginatedList[Branch] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Branch](
      "operation-request-line/get-branch",
      "48455",
      "GET /repos/a%20b/c%2Fd/branches/release%2F1.x HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[BranchOrError] =>
        GetBranch._apply_at(base_url, "a b", "c/d", "release/1.x", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Branch](
      "operation-request-line/get-branch-oo",
      "48456",
      "GET /mock/branches/release%2F1.x HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[BranchOrError] =>
        try
          let json =
            _TestRepositoryJSON("x").update(
              "branches_url", base_url + "/mock/branches{/branch}")
          RepositoryJSONConverter(JSONNav(json), creds)?
            .get_branch("release/1.x")
        else
          Promise[BranchOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Commit](
      "operation-request-line/branch-get-commit-oo",
      "48457",
      "GET /mock/commits/abc123 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CommitOrError] =>
        Branch(
          creds, "main", "abc123", base_url + "/mock/commits/abc123", true)
          .get_commit()
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFileUpdate](
      "operation-request-line/create-repository-file",
      "51500",
      "PUT /repos/a%2Fb/x%20y/contents/a%2Fb%20%23%2B%25%3F%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        CreateRepositoryFile._apply_at(
          base_url, "a/b", "x y", "a/b #+%?&", "m", [], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFileUpdate](
      "operation-request-line/create-repository-file-oo",
      "51501",
      "PUT /mock/contents/a%2Fb HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.create_file("a/b", "m", [], "feature/x")
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFileUpdate](
      "operation-request-line/update-repository-file",
      "51400",
      "PUT /repos/a%2Fb/x%20y/contents/a%2Fb%20%23%2B%25%3F%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        UpdateRepositoryFile._apply_at(
          base_url, "a/b", "x y", "a/b #+%?&", "old", "m", [], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFileUpdate](
      "operation-request-line/update-repository-file-oo",
      "51401",
      "PUT /mock/contents/a%2Fb HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileUpdateOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.update_file("a/b", "old", "m", [], "feature/x")
        else
          Promise[RepositoryFileUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFileDeletion](
      "operation-request-line/delete-repository-file",
      "51600",
      "DELETE /repos/a%2Fb/x%20y/contents/a%2Fb%20%23%2B%25%3F%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        DeleteRepositoryFile._apply_at(
          base_url, "a/b", "x y", "a/b #+%?&", "old", "m", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFileDeletion](
      "operation-request-line/delete-repository-file-oo",
      "51601",
      "DELETE /mock/contents/a%2Fb HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileDeletionOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.delete_file("a/b", "old", "m", "feature/x")
        else
          Promise[RepositoryFileDeletionOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryContent](
      "operation-request-line/get-repository-content",
      "49500",
      "GET /repos/a%2Fb/x%20y/contents/a%2Fb%20%23%2B%25%3F%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryContentOrError]
      =>
        GetRepositoryContent._apply_at(
          base_url, "a/b", "x y", "a/b #+%?&", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryContent](
      "operation-request-line/get-repository-content-oo",
      "49501",
      "GET /mock/contents/a%2Fb?ref=t%2Fx%20%23%2B%25%3F%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryContentOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_content("a/b", "t/x #+%?&")
        else
          Promise[RepositoryContentOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryContent](
      "operation-request-line/get-repository-content/root",
      "49502",
      "GET /repos/a%2Fb/x%20y/contents?ref=main HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryContentOrError]
      =>
        GetRepositoryContent._apply_at(
          base_url, "a/b", "x y", "", creds, "main")
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryContent](
      "operation-request-line/get-repository-content-oo/root",
      "49503",
      "GET /mock/contents HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryContentOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_content("")
        else
          Promise[RepositoryContentOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFile](
      "operation-request-line/get-repository-readme",
      "49504",
      "GET /repos/a%2Fb/x%20y/readme?ref=t%2Fx%20%23%2B%25%3F%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileOrError]
      =>
        GetRepositoryReadme._apply_at(
          base_url, "a/b", "x y", creds, "t/x #+%?&")
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFile](
      "operation-request-line/get-repository-readme-oo",
      "49505",
      "GET /mock/readme HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_readme()
        else
          Promise[RepositoryFileOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryFile](
      "operation-request-line/get-repository-readme-oo/ref",
      "49506",
      "GET /mock/readme?ref=v1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryFileOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_readme("v1")
        else
          Promise[RepositoryFileOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryLicense](
      "operation-request-line/get-repository-license",
      "53104",
      "GET /repos/a%2Fb/x%20y/license?ref=t%2Fx%20%23%2B%25%3F%26 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryLicenseOrError]
      =>
        GetRepositoryLicense._apply_at(
          base_url, "a/b", "x y", creds, "t/x #+%?&")
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryLicense](
      "operation-request-line/get-repository-license-oo",
      "53105",
      "GET /mock/license HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryLicenseOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_license()
        else
          Promise[RepositoryLicenseOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryLicense](
      "operation-request-line/get-repository-license-oo/ref",
      "53106",
      "GET /mock/license?ref=v1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RepositoryLicenseOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_license("v1")
        else
          Promise[RepositoryLicenseOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitReference](
      "operation-request-line/create-git-reference",
      "49400",
      "POST /repos/a%2Fb/r%20x/git/refs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        CreateGitReference._apply_at(
          base_url, "a/b", "r x", "heads/a+#?%", "id\nx", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitReference](
      "operation-request-line/create-git-reference-oo",
      "49402",
      "POST /mock/git/refs HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.create_git_reference("heads/a+#?%", "id\nx")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitReference](
      "operation-request-line/update-git-reference",
      "49404",
      "PATCH /repos/a%2Fb/r%20x/git/refs/heads%2Fa%2B%23%3F%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        UpdateGitReference._apply_at(
          base_url, "a/b", "r x", "heads/a+#?%", "id\nx", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitReference](
      "operation-request-line/update-git-reference/prefix",
      "49424",
      "PATCH /repos/o/r/git/refs/refs%2Fheads%2Ftopic HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        UpdateGitReference._apply_at(
          base_url, "o", "r", "refs/heads/topic", "id", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitReference](
      "operation-request-line/update-git-reference-oo",
      "49407",
      "PATCH /mock/git/refs/tags%2Fv1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.update_git_reference("tags/v1", "id\nx")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-git-reference",
      "49410",
      "DELETE /repos/a%2Fb/r%20x/git/refs/heads%2Fa%2B%23%3F%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteGitReference._apply_at(
          base_url, "a/b", "r x", "heads/a+#?%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-git-reference/prefix",
      "49425",
      "DELETE /repos/o/r/git/refs/refs%2Fheads%2Ftopic HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeleteGitReference._apply_at(
          base_url, "o", "r", "refs/heads/topic", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-git-reference-oo",
      "49411",
      "DELETE /mock/git/refs/heads%2Fa%2B%23%3F%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.delete_git_reference("heads/a+#?%")
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitCommitObject](
      "operation-request-line/create-git-commit",
      "53500",
      "POST /repos/a%2Fb/r%20x/git/commits HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[GitCommitObjectOrError]
      =>
        CreateGitCommit._apply_at(base, "a/b", "r x", "m", "t", [], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitCommitObject](
      "operation-request-line/create-git-commit-oo",
      "53505",
      "POST /mock/git/commits HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[GitCommitObjectOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_commit("m", "t", [])
        else
          Promise[GitCommitObjectOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTree](
      "operation-request-line/create-git-tree",
      "53400",
      "POST /repos/a%2Fb/r%20x/git/trees HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[GitTreeOrError] =>
        CreateGitTree._apply_at(base, "a/b", "r x", [], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTree](
      "operation-request-line/create-git-tree-oo",
      "53405",
      "POST /mock/git/trees HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[GitTreeOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_tree([])
        else
          Promise[GitTreeOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitBlobSummary](
      "operation-request-line/create-git-blob",
      "53300",
      "POST /repos/a%2Fb/r%20x/git/blobs HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[GitBlobSummaryOrError] =>
        CreateGitBlob._apply_at(base, "a/b", "r x", "abc".array(), creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitBlobSummary](
      "operation-request-line/create-git-blob-oo",
      "53305",
      "POST /mock/git/blobs HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[GitBlobSummaryOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_blob("abc".array())
        else
          Promise[GitBlobSummaryOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTag](
      "operation-request-line/create-git-tag",
      "50100",
      "POST /repos/a%2Fb/r%20x/git/tags HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        CreateGitTag._apply_at(base, "a/b", "r x", "v1", "msg", "id", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTag](
      "operation-request-line/create-git-tag-oo",
      "50105",
      "POST /mock/git/tags HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[GitTagOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base, creds)?
          repo.create_git_tag("v1", "msg", "id")
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTree](
      "operation-request-line/get-git-tree",
      "50200",
      "GET /repos/a%2Fb/x%20y/git/trees/heads%2Fa%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at(base_url, "a/b", "x y", "heads/a?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTree](
      "operation-request-line/get-git-tree-oo",
      "50201",
      "GET /mock/git/trees/tags%2Fv1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitTreeOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_git_tree("tags/v1")
        else
          Promise[GitTreeOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTree](
      "operation-request-line/get-git-tree/recursive",
      "50202",
      "GET /repos/a%2Fb/x%20y/git/trees/main?recursive=1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitTreeOrError] =>
        GetGitTree._apply_at(base_url, "a/b", "x y", "main", creds, true)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTree](
      "operation-request-line/get-git-tree-oo/recursive",
      "50203",
      "GET /mock/git/trees/tags%2Fv1?recursive=1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitTreeOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_git_tree("tags/v1", true)
        else
          Promise[GitTreeOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTag](
      "operation-request-line/get-git-tag",
      "49900",
      "GET /repos/a%2Fb/x%20y/git/tags/heads%2Fa%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitTagOrError] =>
        GetGitTag._apply_at(base_url, "a/b", "x y", "heads/a?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitTag](
      "operation-request-line/get-git-tag-oo",
      "49901",
      "GET /mock/git/tags/tags%2Fv1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitTagOrError] =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_git_tag("tags/v1")
        else
          Promise[GitTagOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-repository-collaborator",
      "52200",
      "GET /repos/a%2Fb/r%20x/collaborators/u%2F%3F%23%25 HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckRepositoryCollaborator._apply_at(
          base, "a/b", "r x", "u/?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-repository-collaborator-oo",
      "52201",
      "GET /mock/collaborators/u%2Fv HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        _CheckCollaboratorTests.via_repo(base, "u/v", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryPermission](
      "operation-request-line/get-repository-permission",
      "52100",
      "GET /repos/a%2Fb/r%20x/collaborators/u%2F%3F%23%25/permission HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryPermissionOrError]
      =>
        GetRepositoryPermission._apply_at(base, "a/b", "r x", "u/?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[RepositoryPermission](
      "operation-request-line/get-repository-permission-oo",
      "52101",
      "GET /mock/collaborators/u%2Fv/permission HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[RepositoryPermissionOrError]
      =>
        _RepositoryPermissionTests.via_repo(base, "u/v", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/repository-permission-user",
      "52108",
      "GET /users/login_one/repos HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let json = JSONNav(_RepositoryPermissionTests.data())
          let access = RepositoryPermissionJSONConverter(json, creds)?
          access.collaborator.user._get_repos_at(base)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitBlob](
      "operation-request-line/get-git-blob",
      "50300",
      "GET /repos/a%2Fb/x%20y/git/blobs/heads%2Fa%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitBlobOrError] =>
        GetGitBlob._apply_at(base_url, "a/b", "x y", "heads/a?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitBlob](
      "operation-request-line/get-git-blob-oo",
      "50301",
      "GET /mock/git/blobs/tags%2Fv1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[GitBlobOrError] =>
        try
          _WorkflowDispatchTests.repo(base_url, creds)?.get_git_blob("tags/v1")
        else
          Promise[GitBlobOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitCommitObject](
      "operation-request-line/get-git-commit",
      "53200",
      "GET /repos/a%2Fb/x%20y/git/commits/heads%2Fa%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitCommitObjectOrError]
      =>
        GetGitCommit._apply_at(base_url, "a/b", "x y", "heads/a?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitCommitObject](
      "operation-request-line/get-git-commit-oo",
      "53201",
      "GET /mock/git/commits/tags%2Fv1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitCommitObjectOrError]
      =>
        try
          _WorkflowDispatchTests.repo(base_url, creds)?
            .get_git_commit("tags/v1")
        else
          Promise[GitCommitObjectOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitReference](
      "operation-request-line/get-git-reference",
      "49300",
      "GET /repos/a%2Fb/x%20y/git/ref/heads%2Fa%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        GetGitReference._apply_at(base_url, "a/b", "x y", "heads/a?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[GitReference](
      "operation-request-line/get-git-reference-oo",
      "49301",
      "GET /mock/git/ref/tags%2Fv1 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferenceOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_git_reference("tags/v1")
        else
          Promise[GitReferenceOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[GitReference] val](
      "operation-request-line/get-matching-git-references",
      "49302",
      "GET /repos/a%2Fb/x%20y/git/matching-refs/heads%2Fa%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferencesOrError]
      =>
        GetMatchingGitReferences._apply_at(
          base_url, "a/b", "x y", "heads/a?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[GitReference] val](
      "operation-request-line/get-matching-git-references-oo",
      "49303",
      "GET /mock/git/matching-refs/tags%2F HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferencesOrError]
      =>
        try
          let repo = _WorkflowDispatchTests.repo(base_url, creds)?
          repo.get_matching_git_references("tags/")
        else
          Promise[GitReferencesOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[GitReference] val](
      "operation-request-line/get-matching-git-references/all",
      "49304",
      "GET /repos/a%2Fb/x%20y/git/matching-refs/ HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[GitReferencesOrError]
      =>
        GetMatchingGitReferences._apply_at(base_url, "a/b", "x y", "", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Tag]](
      "operation-request-line/get-repository-tags",
      "48458",
      "GET /repos/a%20b/c%2Fd/tags?per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Tag] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(5)
        | let size: PerPage =>
          GetRepositoryTags._apply_at(base_url, "a b", "c/d", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Tag] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid PerPage test value"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Tag]](
      "operation-request-line/get-repository-tags/default-size",
      "48459",
      "GET /repos/octo/repo/tags HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Tag] | req.RequestError)]
      =>
        GetRepositoryTags._apply_at(base_url, "octo", "repo", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Tag]](
      "operation-request-line/get-repository-tags-oo",
      "48460",
      "GET /mock/tags?per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Tag] | req.RequestError)]
      =>
        try
          let json =
            _TestRepositoryJSON("x").update("tags_url", base_url + "/mock/tags")
          let repo = RepositoryJSONConverter(JSONNav(json), creds)?
          match \exhaustive\ MakePerPage(7)
          | let size: PerPage => repo.get_tags(size)
          | let _: ct.ValidationFailure =>
            Promise[(PaginatedList[Tag] | req.RequestError)]
              .> apply(req.InvalidURL("Invalid PerPage test value"))
          end
        else
          Promise[(PaginatedList[Tag] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Tag]](
      "operation-request-line/get-repository-tags-oo/default-size",
      "48461",
      "GET /mock/tags HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Tag] | req.RequestError)]
      =>
        try
          let json =
            _TestRepositoryJSON("x").update("tags_url", base_url + "/mock/tags")
          RepositoryJSONConverter(JSONNav(json), creds)?.get_tags()
        else
          Promise[(PaginatedList[Tag] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Commit](
      "operation-request-line/tag-get-commit-oo",
      "48462",
      "GET /mock/commits/def456 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CommitOrError] =>
        Tag(
          creds,
          "0.16.0",
          "def456",
          base_url + "/mock/commits/def456",
          "https://example.invalid/zip",
          "https://example.invalid/tar")
          .get_commit()
      } val where authenticated = true))

    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/star-repository",
      "48480",
      "PUT /user/starred/a%2Fb/x%20y HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        StarRepository._apply_at(base_url, "a/b", "x y", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/star-repository-oo",
      "48481",
      "PUT /user/starred/a%2Fb/x%20y HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        try
          _StarringTestRepository("a/b", "x y", creds)?._star_at(base_url)
        else
          Promise[req.DeletedOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/unstar-repository",
      "48482",
      "DELETE /user/starred/a%2Fb/x%20y HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        UnstarRepository._apply_at(base_url, "a/b", "x y", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/unstar-repository-oo",
      "48483",
      "DELETE /user/starred/a%2Fb/x%20y HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        try
          _StarringTestRepository("a/b", "x y", creds)?._unstar_at(base_url)
        else
          Promise[req.DeletedOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-repository-star",
      "48484",
      "GET /user/starred/a%2Fb/x%20y HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        CheckRepositoryStar._apply_at(base_url, "a/b", "x y", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Bool](
      "operation-request-line/check-repository-star-oo",
      "48485",
      "GET /user/starred/a%2Fb/x%20y HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.BoolOrError] =>
        try
          _StarringTestRepository("a/b", "x y", creds)?
            ._is_starred_at(base_url)
        else
          Promise[req.BoolOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-authenticated-user-starred-repositories",
      "48486",
      "GET /user/starred?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetAuthenticatedUserStarredRepositories._apply_at(
            base_url, creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/" +
        "get-authenticated-user-starred-repositories/default-size",
      "48487",
      "GET /user/starred HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetAuthenticatedUserStarredRepositories._apply_at(base_url, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-authenticated-user-starred-repositories-oo",
      "48488",
      "GET /user/starred?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GitHub(creds)
            ._get_authenticated_user_starred_repos_at(base_url, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/" +
        "get-authenticated-user-starred-repositories-oo/default-size",
      "48489",
      "GET /user/starred HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GitHub(creds)._get_authenticated_user_starred_repos_at(base_url)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-starred-repositories",
      "48490",
      "GET /users/a%2Fb/starred?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetUserStarredRepositories._apply_at(base_url, "a/b", creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-starred-repositories/default-size",
      "48491",
      "GET /users/octocat/starred HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetUserStarredRepositories._apply_at(base_url, "octocat", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-starred-repositories-oo",
      "48492",
      "GET /users/a%2Fb/starred?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let data = _TestUserJSON("x").update("login", "a/b")
          let user = UserJSONConverter(JSONNav(data), creds)?
          let size = MakePerPage(13) as PerPage
          user._get_starred_repos_at(base_url, size)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid user test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-user-starred-repositories-oo/default-size",
      "48493",
      "GET /users/a%2Fb/starred HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        try
          let data = _TestUserJSON("x").update("login", "a/b")
          let user = UserJSONConverter(JSONNav(data), creds)?
          user._get_starred_repos_at(base_url)
        else
          Promise[(PaginatedList[Repository] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid user test fixture"))
        end
      } val))

    test(_TestOperationRequestLine[PaginatedList[Milestone]](
      "operation-request-line/get-repository-milestones",
      "48510",
      "GET /repos/a%2Fb/x%20y/milestones" +
        "?state=closed&sort=completeness&direction=desc&per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(7)
        | let size: PerPage =>
          GetRepositoryMilestones._apply_at(
            base_url,
            "a/b",
            "x y",
            creds,
            StateClosed,
            SortByCompleteness,
            SortDescending,
            size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Milestone] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(7) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Milestone]](
      "operation-request-line/get-repository-milestones/default-params",
      "48511",
      "GET /repos/o/r/milestones?state=open&sort=due_on&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        GetRepositoryMilestones._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Milestone]](
      "operation-request-line/get-repository-milestones-oo",
      "48512",
      "GET /mock/milestones" +
        "?state=all&sort=completeness&direction=desc&per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        try
          let repo = _MilestoneTestRepository(base_url, creds)?
          let size = MakePerPage(7) as PerPage
          repo.get_milestones(
            StateAll, SortByCompleteness, SortDescending, size)
        else
          Promise[(PaginatedList[Milestone] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Milestone]](
      "operation-request-line/get-repository-milestones-oo/default-params",
      "48513",
      "GET /mock/milestones?state=open&sort=due_on&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Milestone] | req.RequestError)]
      =>
        try
          let repo = _MilestoneTestRepository(base_url, creds)?
          repo.get_milestones()
        else
          Promise[(PaginatedList[Milestone] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Milestone](
      "operation-request-line/get-milestone",
      "48514",
      "GET /repos/a%2Fb/x%20y/milestones/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        GetMilestone._apply_at(base_url, "a/b", "x y", 42, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Milestone](
      "operation-request-line/get-milestone-oo",
      "48515",
      "GET /mock/milestones/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        try
          _MilestoneTestRepository(base_url, creds)?.get_milestone(42)
        else
          Promise[MilestoneOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Milestone](
      "operation-request-line/create-milestone",
      "48516",
      "POST /repos/a%2Fb/x%20y/milestones HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        CreateMilestone._apply_at(base_url, "a/b", "x y", "v1.0", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Milestone](
      "operation-request-line/create-milestone-oo",
      "48517",
      "POST /mock/milestones HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        try
          _MilestoneTestRepository(base_url, creds)?.create_milestone("v1.0")
        else
          Promise[MilestoneOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Milestone](
      "operation-request-line/update-milestone",
      "48518",
      "PATCH /repos/a%2Fb/x%20y/milestones/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        UpdateMilestone._apply_at(
          base_url, "a/b", "x y", 42, creds where title = "v2.0")
      } val where authenticated = true))
    test(_TestOperationRequestLine[Milestone](
      "operation-request-line/update-milestone-oo",
      "48519",
      "PATCH /mock/milestones/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[MilestoneOrError]
      =>
        try
          _MilestoneTestFixture(base_url, creds)?
            .update(where new_title = "v2.0")
        else
          Promise[MilestoneOrError]
            .> apply(req.InvalidURL("Invalid milestone test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-milestone",
      "48520",
      "DELETE /repos/a%2Fb/x%20y/milestones/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        DeleteMilestone._apply_at(base_url, "a/b", "x y", 42, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-milestone-oo",
      "48521",
      "DELETE /mock/milestones/42 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        try
          _MilestoneTestFixture(base_url, creds)?.delete()
        else
          Promise[req.DeletedOrError]
            .> apply(req.InvalidURL("Invalid milestone test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-milestone-labels",
      "48522",
      "GET /repos/a%2Fb/x%20y/milestones/42/labels?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(13)
        | let size: PerPage =>
          GetMilestoneLabels._apply_at(base_url, "a/b", "x y", 42, creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(13) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-milestone-labels/default-size",
      "48523",
      "GET /repos/o/r/milestones/42/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetMilestoneLabels._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-milestone-labels-oo",
      "48524",
      "GET /mock/milestones/42/labels?per_page=13 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          let ms = _MilestoneTestFixture(base_url, creds)?
          let size = MakePerPage(13) as PerPage
          ms.get_labels(size)
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid milestone test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-milestone-labels-oo/default-size",
      "48525",
      "GET /mock/milestones/42/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        try
          _MilestoneTestFixture(base_url, creds)?.get_labels()
        else
          Promise[(PaginatedList[Label] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid milestone test fixture"))
        end
      } val))

    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-repository-commits",
      "48560",
      "GET /repos/a%2Fb/x%20y/commits" +
        "?sha=feat%2Fv1&path=src%2Fa%20b.pony" +
        "&author=a%2Bb%40ex.com&committer=c%2Fd" +
        "&since=2026-01-01T00%3A00%3A00Z" +
        "&until=2026-02-01T00%3A00%3A00Z&per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(5)
        | let size: PerPage =>
          GetRepositoryCommits._apply_at(
            base_url,
            "a/b",
            "x y",
            creds,
            "feat/v1",
            "src/a b.pony",
            "a+b@ex.com",
            "c/d",
            "2026-01-01T00:00:00Z",
            "2026-02-01T00:00:00Z",
            size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(5) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-repository-commits/default-params",
      "48561",
      "GET /repos/o/r/commits HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        GetRepositoryCommits._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-repository-commits-oo",
      "48562",
      "GET /mock/commits" +
        "?sha=feat%2Fv1&path=src%2Fa%20b.pony" +
        "&author=a%2Bb%40ex.com&committer=c%2Fd" +
        "&since=2026-01-01T00%3A00%3A00Z" +
        "&until=2026-02-01T00%3A00%3A00Z&per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        try
          let repo = _CommitListTestFixture.repo(base_url, creds)?
          let size = MakePerPage(5) as PerPage
          repo.get_commits(
            "feat/v1",
            "src/a b.pony",
            "a+b@ex.com",
            "c/d",
            "2026-01-01T00:00:00Z",
            "2026-02-01T00:00:00Z",
            size)
        else
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-repository-commits-oo/default-params",
      "48563",
      "GET /mock/commits HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        try
          _CommitListTestFixture.repo(base_url, creds)?.get_commits()
        else
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-pull-request-commits",
      "48564",
      "GET /repos/a%2Fb/x%20y/pulls/42/commits?per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(5)
        | let size: PerPage =>
          GetPullRequestCommits._apply_at(
            base_url, "a/b", "x y", 42, creds, size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(5) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-pull-request-commits/default-size",
      "48565",
      "GET /repos/o/r/pulls/42/commits HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        GetPullRequestCommits._apply_at(base_url, "o", "r", 42, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-pull-request-commits-oo",
      "48566",
      "GET /mock/pulls/42/commits?per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        try
          let pr = _CommitListTestFixture.pr(base_url, creds)?
          let size = MakePerPage(5) as PerPage
          pr.get_commits(size)
        else
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[CommitSummary]](
      "operation-request-line/get-pull-request-commits-oo/default-size",
      "48567",
      "GET /mock/pulls/42/commits HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[CommitSummary] | req.RequestError)]
      =>
        try
          _CommitListTestFixture.pr(base_url, creds)?.get_commits()
        else
          Promise[(PaginatedList[CommitSummary] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[Commit](
      "operation-request-line/commit-summary-get-commit-oo",
      "48568",
      "GET /mock/commits/abc123 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[CommitOrError] =>
        try
          _CommitListTestFixture.summary(base_url, creds)?.get_commit()
        else
          Promise[CommitOrError]
            .> apply(req.InvalidURL("Invalid commit summary test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/commit-summary-get-pull-requests-oo",
      "48569",
      "GET /mock/commits/abc123/pulls?per_page=5 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          let cs = _CommitListTestFixture.summary(base_url, creds)?
          let size = MakePerPage(5) as PerPage
          cs.get_pull_requests(size)
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid commit summary test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequest]](
      "operation-request-line/" +
        "commit-summary-get-pull-requests-oo/default-size",
      "48570",
      "GET /mock/commits/abc123/pulls HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequest] | req.RequestError)]
      =>
        try
          _CommitListTestFixture.summary(base_url, creds)?.get_pull_requests()
        else
          Promise[(PaginatedList[PullRequest] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid commit summary test fixture"))
        end
      } val))

    test(_TestOperationRequestLine[PaginatedList[PullRequestReview]](
      "operation-request-line/get-pull-request-reviews",
      "48650",
      "GET /repos/a%2Fb/x%20y/pulls/7/reviews HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
      =>
        GetPullRequestReviews._apply_at(base_url, "a/b", "x y", 7, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReview]](
      "operation-request-line/get-pull-request-reviews/size",
      "48651",
      "GET /repos/a%2Fb/x%20y/pulls/7/reviews?per_page=6 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
      =>
        try
          let size = MakePerPage(6) as PerPage
          GetPullRequestReviews._apply_at(
            base_url, "a/b", "x y", 7, creds, size)
        else
          Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReview]](
      "operation-request-line/get-pull-request-reviews-oo",
      "48652",
      "GET /mock/pulls/7/reviews HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
      =>
        try
          let pr = _ReviewCommentTestFixture.pr(base_url, creds)?
          pr.get_reviews()
        else
          Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReview]](
      "operation-request-line/get-pull-request-reviews-oo/size",
      "48653",
      "GET /mock/pulls/7/reviews?per_page=6 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
      =>
        try
          let size = MakePerPage(6) as PerPage
          let pr = _ReviewCommentTestFixture.pr(base_url, creds)?
          pr.get_reviews(size)
        else
          Promise[(PaginatedList[PullRequestReview] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[RequestedReviewers](
      "operation-request-line/get-requested-reviewers",
      "48740",
      "GET /repos/a%2Fb/x%20y/pulls/7/requested_reviewers HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RequestedReviewersOrError]
      =>
        GetRequestedReviewers._apply_at(base_url, "a/b", "x y", 7, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[RequestedReviewers](
      "operation-request-line/get-requested-reviewers-oo",
      "48741",
      "GET /mock/pulls/7/requested_reviewers HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[RequestedReviewersOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?
            .get_requested_reviewers()
        else
          Promise[RequestedReviewersOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/request-pull-request-reviewers",
      "48742",
      "POST /repos/a%2Fb/x%20y/pulls/7/requested_reviewers HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RequestPullRequestReviewers._apply_at(
          base_url, "a/b", "x y", 7, ["alex"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/request-pull-request-reviewers-oo",
      "48743",
      "POST /mock/pulls/7/requested_reviewers HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.request_reviewers(
            ["alex"])
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/rerequest-pull-request-reviewers",
      "48744",
      "POST /repos/a%2Fb/x%20y/pulls/7/requested_reviewers/rerequest HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RerequestPullRequestReviewers._apply_at(
          base_url, "a/b", "x y", 7, ["alex"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/rerequest-pull-request-reviewers-oo",
      "48745",
      "POST /mock/pulls/7/requested_reviewers/rerequest HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.rerequest_reviewers(
            ["alex"])
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/remove-requested-reviewers",
      "48746",
      "DELETE /repos/a%2Fb/x%20y/pulls/7/requested_reviewers HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        RemoveRequestedReviewers._apply_at(
          base_url, "a/b", "x y", 7, ["alex"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequest](
      "operation-request-line/remove-requested-reviewers-oo",
      "48747",
      "DELETE /mock/pulls/7/requested_reviewers HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?
            .remove_requested_reviewers(["alex"])
        else
          Promise[PullRequestOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/lock-issue",
      "49800",
      "PUT /repos/a%2Fb/x%20y/issues/5000000000/lock HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        LockIssue._apply_at(base_url, "a/b", "x y", 5000000000, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/lock-issue-oo",
      "49801",
      "PUT /custom/issues/42/lock HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?.lock(LockSpam)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/unlock-issue",
      "49802",
      "DELETE /repos/a%2Fb/x%20y/issues/5000000000/lock HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        UnlockIssue._apply_at(base_url, "a/b", "x y", 5000000000, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/unlock-issue-oo",
      "49803",
      "DELETE /custom/issues/42/lock HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[req.DeletedOrError]
      =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?.unlock()
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/reprioritize-sub-issue",
      "53800",
      "PATCH /repos/a%2Fb/x%20y/issues/5000000000/sub_issues/priority HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        ReprioritizeSubIssue._apply_at(
          base_url, "a/b", "x y", 5000000000, 7, BeforeSubIssue(8), creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/reprioritize-sub-issue-oo",
      "53801",
      "PATCH /custom/issues/42/sub_issues/priority HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?
            .reprioritize_sub_issue(7, AfterSubIssue(8))
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/add-sub-issue",
      "53600",
      "POST /repos/a%2Fb/x%20y/issues/5000000000/sub_issues HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        AddSubIssue._apply_at(
          base_url, "a/b", "x y", 5000000000, 7358712786, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/add-sub-issue-oo",
      "53601",
      "POST /custom/issues/42/sub_issues HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?
            .add_sub_issue(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/remove-sub-issue",
      "53602",
      "DELETE /repos/a%2Fb/x%20y/issues/5000000000/sub_issue HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        RemoveSubIssue._apply_at(
          base_url, "a/b", "x y", 5000000000, 7358712786, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/remove-sub-issue-oo",
      "53603",
      "DELETE /custom/issues/42/sub_issue HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?
            .remove_sub_issue(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[IssueFieldValue] val](
      "operation-request-line/update-issue-field-value",
      "54100",
      "POST /repos/a%2Fb/r%20x/issues/5000000000/issue-field-values HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        UpdateIssueFieldValue._apply_at(
          base, "a/b", "r x", 5000000000, 7000000001, "High", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[IssueFieldValue] val](
      "operation-request-line/update-issue-field-value-oo",
      "54101",
      "POST /custom/issues/42/issue-field-values HTTP/1.1",
      {(base: String, creds: req.Credentials)
        : Promise[IssueFieldValuesOrError]
      =>
        try
          _IssueAssigneeTests.issue(base + "/custom", creds)?
            .update_field_value(7000000001, "High")
        else
          Promise[IssueFieldValuesOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-issue-field-value",
      "54200",
      "DELETE /repos/a%2Fb/x%20y/issues/5000000000/" +
        "issue-field-values/7000000001 HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteIssueFieldValue._apply_at(
          base, "a/b", "x y", 5000000000, 7000000001, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-issue-field-value-oo",
      "54201",
      "DELETE /custom/issues/6000000000/issue-field-values/7000000001 HTTP/1.1",
      {(base: String, creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          let data = _IssueWriteResponse.json(base + "/custom", "open")
            .update("number", I64(6000000000))
          IssueJSONConverter(JSONNav(data), creds)?
            .delete_field_value(7000000001)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/add-issue-blocker",
      "53700",
      "POST /repos/a%2Fb/x%20y/issues/5000000000/" +
        "dependencies/blocked_by HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueBlocker._apply_at(
          base_url, "a/b", "x y", 5000000000, 7358712786, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/add-issue-blocker-oo",
      "53701",
      "POST /custom/issues/42/dependencies/blocked_by HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?
            .add_blocker(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/remove-issue-blocker",
      "53702",
      "DELETE /repos/a%2Fb/x%20y/issues/5000000000/" +
        "dependencies/blocked_by/7358712786 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        RemoveIssueBlocker._apply_at(
          base_url, "a/b", "x y", 5000000000, 7358712786, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/remove-issue-blocker-oo",
      "53703",
      "DELETE /custom/issues/42/dependencies/blocked_by/7358712786 HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?
            .remove_blocker(7358712786)
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/add-issue-assignees",
      "49200",
      "POST /repos/a%2Fb/x%20y/issues/5000000000/assignees HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        AddIssueAssignees._apply_at(
          base_url, "a/b", "x y", 5000000000, ["amy"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/add-issue-assignees-oo",
      "49201",
      "POST /custom/issues/42/assignees HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?
            .add_assignees(["amy"])
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/remove-issue-assignees",
      "49202",
      "DELETE /repos/a%2Fb/x%20y/issues/5000000000/assignees HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        RemoveIssueAssignees._apply_at(
          base_url, "a/b", "x y", 5000000000, ["amy"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Issue](
      "operation-request-line/remove-issue-assignees-oo",
      "49203",
      "DELETE /custom/issues/42/assignees HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[IssueOrError] =>
        try
          _IssueAssigneeTests.issue(base_url + "/custom", creds)?
            .remove_assignees(["amy"])
        else
          Promise[IssueOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[Label] val](
      "operation-request-line/add-issue-labels",
      "48710",
      "POST /repos/a%2Fb/x%20y/issues/7/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        AddIssueLabels._apply_at(base_url, "a/b", "x y", 7, ["bug"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[Label] val](
      "operation-request-line/add-issue-labels-oo",
      "48711",
      "POST /mock/issue-labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        try
          _LabelTestIssue(base_url, creds)?.add_labels(["bug"])
        else
          Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[Label] val](
      "operation-request-line/set-issue-labels",
      "48712",
      "PUT /repos/a%2Fb/x%20y/issues/7/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        SetIssueLabels._apply_at(base_url, "a/b", "x y", 7, ["bug"], creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[Label] val](
      "operation-request-line/set-issue-labels-oo",
      "48713",
      "PUT /mock/issue-labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        try
          _LabelTestIssue(base_url, creds)?.set_labels(["bug"])
        else
          Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[Label] val](
      "operation-request-line/remove-issue-label",
      "48714",
      "DELETE /repos/a%2Fb/x%20y/issues/7/labels/a%2Fb%20%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        RemoveIssueLabel._apply_at(base_url, "a/b", "x y", 7, "a/b ?#%", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[Array[Label] val](
      "operation-request-line/remove-issue-label-oo",
      "48715",
      "DELETE /issues/42/labels/a%2Fb%20%3F%23%25 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueLabelsOrError]
      =>
        try
          _LabelWriteIssue(base_url, creds)?.remove_label("a/b ?#%")
        else
          Promise[IssueLabelsOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestBranchUpdate](
      "operation-request-line/update-pull-request-branch",
      "49700",
      "PUT /repos/a%2Fb/r%20x/pulls/306/update-branch HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        UpdatePullRequestBranch._apply_at(base_url, "a/b", "r x", 306, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestBranchUpdate](
      "operation-request-line/update-pull-request-branch-oo",
      "49701",
      "PUT /mock/update-branch HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestBranchUpdateOrError]
      =>
        try
          let pr = _BranchUpdateTests.pr(base_url + "/mock", creds)?
          pr.update_branch()
        else
          Promise[PullRequestBranchUpdateOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestMergeResult](
      "operation-request-line/merge-pull-request",
      "48690",
      "PUT /repos/a%2Fb/x%20y/pulls/42/merge HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        MergePullRequest._apply_at(base_url, "a/b", "x y", 42, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestMergeResult](
      "operation-request-line/merge-pull-request-oo",
      "48691",
      "PUT /repos/o/r/pulls/42/merge HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestMergeResultOrError]
      =>
        try
          _PRMergeTestFixture.pr(base_url, 42, creds)?.merge()
        else
          Promise[PullRequestMergeResultOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/get-pull-request-review",
      "48654",
      "GET /repos/a%2Fb/x%20y/pulls/7/reviews/401 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        GetPullRequestReview._apply_at(base_url, "a/b", "x y", 7, 401, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/get-pull-request-review-oo",
      "48655",
      "GET /mock/pulls/7/reviews/401 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          let pr = _ReviewCommentTestFixture.pr(base_url, creds)?
          pr.get_review(401)
        else
          Promise[PullRequestReviewOrError]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-review-comments-for-review",
      "48656",
      "GET /repos/a%2Fb/x%20y/pulls/7/reviews/401/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetPullRequestReviewCommentsForReview._apply_at(
          base_url, "a/b", "x y", 7, 401, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-review-comments-for-review/size",
      "48657",
      "GET /repos/a%2Fb/x%20y/pulls/7/reviews/401/comments?per_page=6 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          let size = MakePerPage(6) as PerPage
          GetPullRequestReviewCommentsForReview._apply_at(
            base_url, "a/b", "x y", 7, 401, creds, size)
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-review-comments-for-review-oo",
      "48658",
      "GET /mock/pulls/7/reviews/401/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          let review = _ReviewFixture.review(base_url, creds)?
          review.get_comments()
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-review-comments-for-review-oo/size",
      "48659",
      "GET /mock/pulls/7/reviews/401/comments?per_page=6 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          let size = MakePerPage(6) as PerPage
          let review = _ReviewFixture.review(base_url, creds)?
          review.get_comments(size)
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))

    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-repository-pr-review-comments",
      "48590",
      "GET /repos/a%2Fb/x%20y/pulls/comments" +
        "?sort=updated&direction=desc" +
        "&since=2026-01-01T00%3A00%3A00Z&per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(7)
        | let size: PerPage =>
          GetRepositoryPullRequestReviewComments._apply_at(
            base_url,
            "a/b",
            "x y",
            creds,
            SortByUpdated,
            SortDescending,
            "2026-01-01T00:00:00Z",
            size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(7) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-repository-pr-review-comments/default",
      "48591",
      "GET /repos/o/r/pulls/comments?sort=created&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetRepositoryPullRequestReviewComments._apply_at(
          base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-repository-pr-review-comments-oo",
      "48592",
      "GET /mock/pulls/comments" +
        "?sort=updated&direction=desc" +
        "&since=2026-01-01T00%3A00%3A00Z&per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          let repo = _ReviewCommentTestFixture.repo(base_url, creds)?
          let size = MakePerPage(7) as PerPage
          repo.get_pull_request_review_comments(
            SortByUpdated, SortDescending, "2026-01-01T00:00:00Z", size)
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-repository-pr-review-comments-oo/default",
      "48593",
      "GET /mock/pulls/comments?sort=created&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          _ReviewCommentTestFixture.repo(base_url, creds)?
            .get_pull_request_review_comments()
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-pr-review-comments",
      "48594",
      "GET /repos/a%2Fb/x%20y/pulls/7/comments" +
        "?sort=updated&direction=desc" +
        "&since=2026-01-01T00%3A00%3A00Z&per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        match \exhaustive\ MakePerPage(7)
        | let size: PerPage =>
          GetPullRequestReviewComments._apply_at(
            base_url,
            "a/b",
            "x y",
            7,
            creds,
            SortByUpdated,
            SortDescending,
            "2026-01-01T00:00:00Z",
            size)
        | let _: ct.ValidationFailure =>
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.InvalidURL("MakePerPage(7) failed"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-pr-review-comments/default",
      "48595",
      "GET /repos/o/r/pulls/7/comments?sort=created&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        GetPullRequestReviewComments._apply_at(base_url, "o", "r", 7, creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-pr-review-comments-oo",
      "48596",
      "GET /mock/pulls/7/comments" +
        "?sort=updated&direction=desc" +
        "&since=2026-01-01T00%3A00%3A00Z&per_page=7 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          let pr = _ReviewCommentTestFixture.pr(base_url, creds)?
          let size = MakePerPage(7) as PerPage
          pr.get_review_comments(
            SortByUpdated, SortDescending, "2026-01-01T00:00:00Z", size)
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PaginatedList[PullRequestReviewComment]](
      "operation-request-line/get-pr-review-comments-oo/default",
      "48597",
      "GET /mock/pulls/7/comments?sort=created&direction=asc HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.get_review_comments()
        else
          Promise[(PaginatedList[PullRequestReviewComment] | req.RequestError)]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/create-pull-request-review",
      "48670",
      "POST /repos/a%2Fb/x%20y/pulls/7/reviews HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        CreatePullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, ApproveReview, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/create-pull-request-review-oo",
      "48671",
      "POST /mock/pulls/7/reviews HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?.create_review(
            RequestReviewChanges("fix \"x\"\nnext"), "abc")
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/submit-pull-request-review",
      "48672",
      "POST /repos/a%2Fb/x%20y/pulls/7/reviews/5612643745/events HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        SubmitPullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, CommentOnReview("text"), creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/submit-pull-request-review-oo",
      "48673",
      "POST /mock/pulls/7/reviews/401/events HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.submit(
            ApproveReview("thanks"))
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/update-pull-request-review",
      "51000",
      "PUT /repos/a%2Fb/x%20y/pulls/7/reviews/5612643745 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        UpdatePullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, "a\n\"b\"", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/update-pull-request-review-oo",
      "51001",
      "PUT /mock/pulls/7/reviews/401 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.update("thanks")
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/dismiss-pull-request-review",
      "51300",
      "PUT /repos/a%2Fb/x%20y/pulls/7/reviews/5612643745/dismissals HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        DismissPullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, "a\n\"b\"", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/dismiss-pull-request-review-oo",
      "51301",
      "PUT /mock/pulls/7/reviews/401/dismissals HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.dismiss("thanks")
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/delete-pending-pull-request-review",
      "51100",
      "DELETE /repos/a%2Fb/x%20y/pulls/7/reviews/5612643745 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        DeletePendingPullRequestReview._apply_at(
          base_url, "a/b", "x y", 7, 5612643745, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReview](
      "operation-request-line/delete-pending-pull-request-review-oo",
      "51101",
      "DELETE /mock/pulls/7/reviews/401 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewOrError]
      =>
        try
          _ReviewFixture.review(base_url, creds)?.delete()
        else
          Promise[PullRequestReviewOrError] .> apply(req.ConversionFailed)
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/get-pr-review-comment",
      "48598",
      "GET /repos/a%2Fb/x%20y/pulls/comments/301 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        GetPullRequestReviewComment._apply_at(
          base_url, "a/b", "x y", 301, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/get-pr-review-comment-oo",
      "48599",
      "GET /mock/pulls/comments/301 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        try
          _ReviewCommentTestFixture.repo(base_url, creds)?
            .get_pull_request_review_comment(301)
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.InvalidURL("Invalid repository test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/create-pr-review-comment",
      "48600",
      "POST /repos/a%2Fb/x%20y/pulls/7/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewComment._apply_at(
          base_url,
          "a/b",
          "x y",
          7,
          "text",
          "abc123",
          "src/a.pony",
          LineComment(42),
          creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/create-pr-review-comment-oo",
      "48601",
      "POST /mock/pulls/7/comments HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        try
          _ReviewCommentTestFixture.pr(base_url, creds)?
            .create_review_comment(
              "text", "abc123", "src/a.pony", LineComment(42))
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.InvalidURL("Invalid pull request test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/create-pr-review-comment-reply",
      "48602",
      "POST /repos/a%2Fb/x%20y/pulls/7/comments/301/replies HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        CreatePullRequestReviewCommentReply._apply_at(
          base_url, "a/b", "x y", 7, 301, "reply text", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/create-pr-review-comment-reply-oo",
      "48603",
      "POST /mock/pulls/7/comments/301/replies HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        try
          _ReviewCommentTestFixture.comment(base_url, creds)?
            .reply("reply text")
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.InvalidURL("Invalid review comment test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/update-pr-review-comment",
      "48604",
      "PATCH /repos/a%2Fb/x%20y/pulls/comments/301 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        UpdatePullRequestReviewComment._apply_at(
          base_url, "a/b", "x y", 301, "updated", creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[PullRequestReviewComment](
      "operation-request-line/update-pr-review-comment-oo",
      "48605",
      "PATCH /mock/pulls/comments/301 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[PullRequestReviewCommentOrError]
      =>
        try
          _ReviewCommentTestFixture.comment(base_url, creds)?
            .update("updated")
        else
          Promise[PullRequestReviewCommentOrError]
            .> apply(req.InvalidURL("Invalid review comment test fixture"))
        end
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-pr-review-comment",
      "48606",
      "DELETE /repos/a%2Fb/x%20y/pulls/comments/301 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        DeletePullRequestReviewComment._apply_at(
          base_url, "a/b", "x y", 301, creds)
      } val where authenticated = true))
    test(_TestOperationRequestLine[req.Deleted](
      "operation-request-line/delete-pr-review-comment-oo",
      "48607",
      "DELETE /mock/pulls/comments/301 HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[req.DeletedOrError]
      =>
        try
          _ReviewCommentTestFixture.comment(base_url, creds)?.delete()
        else
          Promise[req.DeletedOrError]
            .> apply(req.InvalidURL("Invalid review comment test fixture"))
        end
      } val where authenticated = true))

    test(_TestOperationRequestLine[Repository](
      "operation-request-line/get-repository",
      "48231",
      "GET /repos/o/r HTTP/1.1",
      {(base_url: String, creds: req.Credentials): Promise[RepositoryOrError] =>
        GetRepository._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Label]](
      "operation-request-line/get-repository-labels",
      "48232",
      "GET /repos/o/r/labels HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Label] | req.RequestError)]
      =>
        GetRepositoryLabels._apply_at(base_url, "o", "r", creds)
      } val))
    test(_TestOperationRequestLine[PaginatedList[Repository]](
      "operation-request-line/get-organization-repositories",
      "48233",
      "GET /orgs/org/repos HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[(PaginatedList[Repository] | req.RequestError)]
      =>
        GetOrganizationRepositories._apply_at(base_url, "org", creds)
      } val))

    test(_TestOperationRequestLine[SearchResults[Issue]](
      "operation-request-line/search-issues",
      "48234",
      "GET /search/issues?q=is%3Aopen HTTP/1.1",
      {(base_url: String, creds: req.Credentials)
        : Promise[IssueSearchResultsOrError]
      =>
        SearchIssues._apply_at(base_url, "is:open", creds)
      } val))

class \nodoc\ _TestIssueCommentsURLDefaultHost is UnitTest
  fun name(): String =>
    "issue-comments-url/default-host"

  fun ref apply(h: TestHelper) =>
    match \exhaustive\ IssueCommentsURL("o", "r", 7)
    | let u: String =>
      h.assert_eq[String](
        "https://api.github.com/repos/o/r/issues/7/comments", u)
    | let e: ut.URITemplateParseError =>
      h.fail("template failed to parse: " + e.message)
    end

class \nodoc\ iso _TestOperationRequestLine[A: Any val] is UnitTest
  """
  Calls an operation against `_TestRequestLineResponder` and passes when the
  operation's promise holds the error for the expected request line.
  Authenticated cases also require the supplied bearer token.
  """
  let _name: String
  let _port: String
  let _authenticated: Bool
  let _expected_line: String
  let _call: {(String, req.Credentials): Promise[(A | req.RequestError)]} val

  new iso create(
    name': String,
    port: String,
    expected_line: String,
    call: {(String, req.Credentials): Promise[(A | req.RequestError)]} val,
    authenticated: Bool = false)
  =>
    _name = name'
    _port = port
    _authenticated = authenticated
    _expected_line = expected_line
    _call = call

  fun name(): String =>
    _name

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let token = if _authenticated then _TestToken("ghp_user")? end
    let creds = req.Credentials(TCPConnectAuth(h.env.root), token, sslctx)
    let echo = _TestRequestLineResponder()
    let responder: _Responder =
      if _authenticated then
        {(request: String)(echo): String =>
          if request.contains("\r\nauthorization: Bearer ghp_user\r\n") then
            echo(request)
          else
            "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
          end
        } val
      else
        echo
      end
    let base_url = _TestURL(_TestHost(), _port, "")
    let expected_line = _expected_line
    let call = _call

    h.long_test(10_000_000_000)
    let listener =
      _MockHTTPListener(
        h,
        _port,
        sslctx,
        responder,
        {()(h, creds, base_url, expected_line, call) =>
          call(base_url, creds).next[None](
            {(result: (A | req.RequestError)) =>
              if _TestCheck418Body[A](h, result, expected_line) then
                h.complete(true)
              end
            })
        } val)
    h.dispose_when_done(listener)

class \nodoc\ _TestAuthenticatedUser is UnitTest
  fun name(): String => "user/authenticated-lookup"

  fun ref apply(h: TestHelper) ? =>
    let sslctx = _TestSSLContext(h)?
    let port = "48269"
    let base_url = _TestURL(_TestHost(), port, "")
    let creds =
      req.Credentials(
        TCPConnectAuth(h.env.root),
        _TestToken("ghp_user")?,
        sslctx)
    let responder: _Responder =
      {(request: String): String =>
        if request.contains("\r\nauthorization: Bearer ghp_user\r\n") then
          let body = _TestUserJSON("self").print()
          "HTTP/1.1 200 OK\r\nContent-Length: " + body.size().string() +
            "\r\n\r\n" + consume body
        else
          "HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n"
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
          GetAuthenticatedUser._apply_at(base_url, creds).next[None](
            {(result: UserOrError) =>
              match \exhaustive\ result
              | let user: User =>
                h.assert_eq[String]("login_self", user.login)
                h.assert_eq[I64](1, user.id)
                h.complete(true)
              | let e: req.RequestError =>
                h.fail(e.message())
                h.complete(false)
              end
            })
        } val)
    h.dispose_when_done(listener)
