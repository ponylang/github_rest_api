use "pony_test"
use req = "request"


actor \nodoc\ Main is TestList
  new create(env: Env) =>
    PonyTest(env, this)

  new make() =>
    None

  fun tag tests(test: PonyTest) =>
    test(_TestExtractPaginationLinksNoLinks)
    test(_TestExtractPaginationLinksInvalidHeader)
    test(_TestExtractPaginationLinksFirstPage)
    test(_TestExtractPaginationLinksLastPage)
    test(_TestExtractPaginationLinksBetweenPages)
    test(_TestGitPersonJSONConverterPreservesValues)
    test(_TestGitPersonJSONConverterMissingField)
    test(_TestUserJSONConverterPreservesValues)
    test(_TestUserJSONConverterMissingField)
    test(_TestReleaseJSONConverterPreservesValues)
    test(_TestReleaseJSONConverterMissingField)
    test(_TestPullRequestJSONConverterPreservesValues)
    test(_TestPullRequestJSONConverterMissingField)
    test(_TestPullRequestMergeTimestamp)
    test(_TestPullRequestBaseJSONConverterPreservesValues)
    test(_TestPullRequestBaseJSONConverterMissingField)
    test(_TestIssueCommentJSONConverterPreservesValues)
    test(_TestIssueCommentJSONConverterMissingField)
    test(_TestGistCommentJSONConverterPreservesValues)
    test(_TestGistCommentJSONConverterMissingField)
    test(_TestGistCommitJSONConverterPreservesValues)
    test(_TestGistCommitJSONConverterMissingField)
    test(_TestLicenseJSONConverterPreservesValues)
    test(_TestLicenseJSONConverterMissingField)
    test(_TestCommitFileJSONConverterPreservesValues)
    test(_TestCommitFileJSONConverterMissingField)
    test(_TestPullRequestFileJSONConverterPreservesValues)
    test(_TestPullRequestFileJSONConverterMissingField)
    test(_TestPullRequestFileJSONConverterInvalidStatus)
    test(_TestGistChangeStatusJSONConverterPreservesValues)
    test(_TestGistChangeStatusJSONConverterMissingField)
    test(_TestLabelJSONConverterPreservesValues)
    test(_TestLabelJSONConverterMissingField)
    test(_TestIssuePRJSONConverterPreservesValues)
    test(_TestIssuePRJSONConverterMissingField)
    test(_TestIssuePRJSONConverterAbsentMergedAt)
    test(_TestIssuePRJSONConverterInvalidMergedAt)
    test(_TestAssetJSONConverterPreservesValues)
    test(_TestAssetJSONConverterMissingField)
    test(_TestGistFileJSONConverterPreservesValues)
    test(_TestGistFileJSONConverterMissingField)
    test(_TestGistFileJSONConverterAbsentOptionalFields)
    test(_TestGistFileJSONConverterMalformedOptionalFields)
    test(_TestGistFileJSONConverterNullOptionalFields)
    test(_TestGitCommitJSONConverterPreservesValues)
    test(_TestGitCommitJSONConverterMissingField)
    test(_TestCommitJSONConverterPreservesValues)
    test(_TestCommitJSONConverterMissingField)
    test(_TestCommitSummaryJSONConverterPreservesValues)
    test(_TestCommitSummaryJSONConverterMissingField)
    test(_TestBranchJSONConverterPreservesValues)
    test(_TestBranchJSONConverterMissingField)
    test(_TestTagJSONConverterPreservesValues)
    test(_TestTagJSONConverterMissingField)
    test(_TestMilestoneJSONConverterPreservesValues)
    test(_TestMilestoneJSONConverterMissingField)
    test(_TestMilestoneJSONConverterNullAndAbsentOptionalFields)
    test(_TestMilestoneJSONConverterNullCreator)
    test(_TestPRReviewCommentJSONConverterPreservesValues)
    test(_TestPRReviewCommentJSONConverterMissingField)
    test(_TestPRReviewCommentJSONConverterOptionalFields)
    test(_TestIssueJSONConverterPreservesValues)
    test(_TestIssueJSONConverterMissingField)
    test(_TestIssueJSONConverterInvalidID)
    test(_TestIssueJSONConverterAbsentPullRequest)
    test(_TestRepoJSONConverterPreservesValues)
    test(_TestRepoJSONConverterMissingField)
    test(_TestRepoJSONConverterAbsentOptionalFields)
    test(_TestRepoJSONConverterMalformedOptionalFields)
    test(_TestRepoJSONConverterNullOptionalFields)
    test(_TestRepoJSONConverterOtherLicense)
    test(_TestNullableFieldsRejectWrongTypes)
    test(_TestReleaseJSONConverterAbsentBody)
    test(_TestReleaseJSONConverterDraft)
    test(_TestRepoJSONConverterOwnerNullGravatar)
    test(_TestGistJSONConverterPreservesValues)
    test(_TestGistJSONConverterMissingField)
    test(_TestGistJSONConverterAbsentOptionalFields)
    test(_TestGistJSONConverterMalformedOptionalFields)
    test(_TestGistJSONConverterNullOptionalFields)
    test(_TestGistCommentJSONConverterOptionalUser)
    test(_TestGistCommitJSONConverterOptionalUser)
    test(_TestStringOrNoneReturnsString)
    test(_TestStringOrNoneReturnsNone)
    test(_TestStringOrNoneRaisesOnInvalid)
    test(_TestJSONTypeStringAllArms)
    test(_TestJSONTypeStringI64Property)
    test(_TestDeletedResultReceiverSuccess)
    test(_TestDeletedResultReceiverFailure)
    test(_TestBoolResultReceiverSuccessTrue)
    test(_TestBoolResultReceiverSuccessFalse)
    test(_TestBoolResultReceiverFailure)
    test(_TestResultReceiverSuccess)
    test(_TestResultReceiverConverterError)
    test(_TestResultReceiverFailure)
    test(_TestPaginatedResultReceiverSuccess)
    test(_TestPaginatedResultReceiverConverterError)
    test(_TestPaginatedResultReceiverNotAnArray)
    test(_TestPaginatedResultReceiverFailure)
    test(_TestSearchResultReceiverSuccess)
    test(_TestSearchResultReceiverConverterError)
    test(_TestSearchResultReceiverFailure)
    test(_TestReceiverCredentialsResultReceiver)
    test(_TestReceiverCredentialsResultReceiverRedirect)
    test(_TestReceiverCredentialsPaginatedReceiver)
    test(_TestReceiverCredentialsPaginatedRedirect)
    test(_TestReceiverCredentialsSearchReceiver)
    test(_TestJSONRequesterGetSuccess)
    test(_TestJSONRequesterGetFailure)
    test(_TestJSONRequesterPostSuccess)
    test(_TestJSONRequesterGetRedirect)
    test(_TestJSONRequesterGetParseError)
    test(_TestNoContentDeleteSuccess)
    test(_TestNoContentDeleteFailure)
    test(_TestNoContentRequesterInvalidURL)
    test(_TestCheckRequester204)
    test(_TestCheckRequester404)
    test(_TestCheckRequesterOther)
    test(_TestCheckRequesterInvalidURL)
    test(_TestJSONRequesterRejectsControlCharsURL)
    test(_TestLinkedRequesterRejectsControlCharsURL)
    test(_TestNoContentRequesterRejectsControlCharsURL)
    test(_TestCheckRequesterRejectsControlCharsURL)
    test(_TestJSONRequesterRejectsHTTPURL)
    test(_TestLinkedRequesterRejectsHTTPURL)
    test(_TestNoContentRequesterRejectsHTTPURL)
    test(_TestCheckRequesterRejectsHTTPURL)
    test(_TestLinkedWithLink)
    test(_TestLinkedNoLink)
    test(_TestLinkedFailure)
    test(_TestLinkedRequesterInvalidJSON)
    test(_TestJSONRequesterRateLimited)
    test(_TestLinkedRequesterRateLimited)
    test(_TestNoContentRequesterRateLimited)
    test(_TestCheckRequesterRateLimited)
    test(_TestBearerTokenSent)
    test(_TestNoTokenNoAuthHeader)
    test(_TestSearchConverterExtractsLinks)
    test(_TestSearchConverterNoLinks)
    test(_TestListConverterExtractsLinks)
    test(_TestListConverterPageUsesApplyCredentials)
    test(_TestSearchConverterPageUsesApplyCredentials)
    test(_TestListConverterNoLinks)
    test(_TestSearchNextPageFollowsLink)
    test(_TestSearchPrevPageFollowsLink)
    test(_TestListNextPageFollowsLink)
    test(_TestListPrevPageFollowsLink)
    test(_TestIssueListQueryParamsInclusionRule)
    test(_TestPerPageValidValues)
    test(_TestPerPageInvalidValues)
    test(_TestRepositoryGetIssuesSendsQuery)
    test(_TestRepositoryGetIssuesDefaultQuery)
    _IssueCommentOperationTests.tests(test)
    _PullListTests.tests(test)
    _IssueWriteTests.tests(test)
    _IssueAssigneeTests.tests(test)
    _ParentIssueTests.tests(test)
    _IssueBlockerTests.tests(test)
    _BlockedIssueTests.tests(test)
    _SubIssueTests.tests(test)
    _OrganizationIssueFieldTests.tests(test)
    _TestDeleteIssueFieldValue.tests(test)
    _UpdateIssueFieldValueTests.tests(test)
    _IssueEventTests.tests(test)
    _IssueFieldValueTests.tests(test)
    _SubIssueWriteTests.tests(test)
    _ReprioritizeSubIssueTests.tests(test)
    _IssueBlockerWriteTests.tests(test)
    _IssueLockTests.tests(test)
    _PullWriteTests.tests(test)
    _GenerateReleaseNotesTests.tests(test)
    _ReleaseLookupTests.tests(test)
    _ReleaseWriteTests.tests(test)
    _ReleaseAssetTests.tests(test)
    _UploadAssetTests.tests(test)
    _DownloadTests.tests(test)
    _RepositoryDispatchTests.tests(test)
    _WorkflowDispatchTests.tests(test)
    _WorkflowTests.tests(test)
    _WorkflowStateTests.tests(test)
    _WorkflowRunTests.tests(test)
    _WorkflowRunControlTests.tests(test)
    _WorkflowJobTests.tests(test)
    _RepositoryLanguagesTests.tests(test)
    _RepositoryTopicsTests.tests(test)
    _CollaboratorTests.tests(test)
    _SetRepositoryTopicsTests.tests(test)
    _ActionsCacheTests.tests(test)
    _TestDeleteActionsCache.tests(test)
    _WorkflowArtifactTests.tests(test)
    _DeleteWorkflowArtifactTests.tests(test)
    _CheckRunTests.tests(test)
    _CheckSuiteTests.tests(test)
    _CheckRunAnnotationTests.tests(test)
    _CommitStatusTests.tests(test)
    _CreateStatusTests.tests(test)
    _OrganizationPackageTests.tests(test)
    _PackageVersionTests.tests(test)
    _DeletePackageTests.tests(test)
    _LabelOperationTests.tests(test)
    _IssueLabelWriteTests.tests(test)
    _ContributorTests.tests(test)
    _RepositoryListAndAssigneeTests.tests(test)
    _PullRequestMergeAndCommitPRTests.tests(test)
    _BranchUpdateTests.tests(test)
    _MergePullRequestTests.tests(test)
    _BranchAndTagTests.tests(test)
    _RepositoryContentTests.tests(test)
    _RepositoryLicenseTests.tests(test)
    _RepositoryFileUpdateTests.tests(test)
    _RepositoryFileDeletionTests.tests(test)
    _CheckCollaboratorTests.tests(test)
    _RepositoryPermissionTests.tests(test)
    _GitBlobTests.tests(test)
    _GitCommitObjectTests.tests(test)
    _GitReferenceTests.tests(test)
    _GitTreeTests.tests(test)
    _GitTagTests.tests(test)
    _CreateGitCommitTests.tests(test)
    _CreateGitTreeTests.tests(test)
    _CreateGitBlobTests.tests(test)
    _CreateGitTagTests.tests(test)
    _GitReferenceWriteTests.tests(test)
    _RepositoryStarringTests.tests(test)
    _MilestoneTests.tests(test)
    _CommitListTests.tests(test)
    _CommitComparisonTests.tests(test)
    _PullRequestReviewCommentTests.tests(test)
    _PullRequestReviewTests.tests(test)
    _ReviewWriteTests.tests(test)
    _RequestedReviewerTests.tests(test)
    _OperationRequestLineTests.tests(test)
    _OperationRequestBodyTests.tests(test)
    _TestPaginatedCommentsFilesTests.tests(test)
    _TestCommitFilesTests.tests(test)
    test(_TestModelTemplateInvalidURL)
    test(_TestJSONRequesterSendsGitHubHeaders)
    test(_TestNoContentRequesterSendsGitHubHeaders)
    test(_TestCheckRequesterSendsGitHubHeaders)
    test(_TestLinkedJSONRequesterSendsGitHubHeaders)
    test(_TestDefaultSSLJSONRequesterRejectsUntrustedCert)
    test(_TestDefaultSSLNoContentRequesterRejectsUntrustedCert)
    test(_TestDefaultSSLCheckRequesterRejectsUntrustedCert)
    test(_TestDefaultSSLLinkedJSONRequesterRejectsUntrustedCert)
    test(_TestDefaultSSLSharedAcrossConcurrentRequests)
    test(_TestDefaultSSLVerifiesGitHub)
    test(_TestIntegrationGetRepository)
    test(_TestIntegrationGetRepositoryIssues)
    test(_TestIntegrationGetPullRequest)
    test(_TestIntegrationGetPublicGists)
    test(_TestJSONRequesterRefusesCrossOriginRedirect)
    test(_TestLinkedJSONRequesterRefusesCrossOriginRedirect)
    test(_TestLinkedJSONRequesterFollowsSameOriginRedirect)
    test(_TestJSONRequesterRefusesCrossSchemeRedirect)
    test(_TestJSONRequesterRelativeRedirect)
    test(_TestLinkedJSONRequesterRelativeRedirect)
    test(_TestJSONRequesterRefusedRedirectIgnoresParseError)
    test(_TestLinkedJSONRequesterRefusedRedirectIgnoresParseError)
    test(_TestJSONRequesterFollowedRedirectIgnoresParseError)
    test(_TestLinkedJSONRequesterFollowedRedirectIgnoresParseError)
    test(_TestJSONRequesterFollowsMaxRedirects)
    test(_TestLinkedJSONRequesterFollowsMaxRedirects)
    test(_TestJSONRequesterRefusesTooManyRedirects)
    test(_TestLinkedJSONRequesterRefusesTooManyRedirects)
    test(_TestJSONRequesterInvalidRedirectLocation)
    test(_TestLinkedJSONRequesterInvalidRedirectLocation)
    test(_TestJSONRequesterGetFollows302And308)
    test(_TestLinkedJSONRequesterFollows302And308)
    test(_TestJSONRequesterPostFollows307And308)
    test(_TestJSONRequesterPostDoesNotFollow301)
    test(_TestJSONRequesterPostDoesNotFollow302)
    test(_TestJSONRequesterPostDoesNotFollow303)
    test(_TestJSONRequesterPostRefusesCrossOrigin307)
    test(_TestJSONRequesterPostRefusesTooMany307)
    test(_TestJSONRequesterPatchFollows307)
    test(_TestJSONRequesterPatchDoesNotFollow302)
    test(_TestNoContentDeleteFollows307And308)
    test(_TestNoContentDeleteFollowsMaxRedirects)
    test(_TestNoContentDeleteRefusesTooManyRedirects)
    test(_TestNoContentDeleteRefusesCrossOrigin307)
    test(_TestNoContentDeleteRefusedRedirectIgnoresParseError)
    test(_TestNoContentDeleteFollowedRedirectIgnoresParseError)
    test(_TestNoContentDeleteDoesNotFollow301)
    test(_TestNoContentDeleteDoesNotFollow302)
    test(_TestNoContentDeleteDoesNotFollow303)
    test(_TestNoContentPutFollows307)
    test(_TestNoContentPutDoesNotFollow301)
    test(_TestJSONRequesterPostMissingLocation307)
    test(_TestNoContentDeleteMissingLocation307)
    test(_TestJSONRequesterPostFollowsMaxRedirects)
    test(_TestCheckRequesterFollowsSameOriginRedirect)
    test(_TestCheckRequesterFollows302And308)
    test(_TestCheckRequesterRefusesCrossOriginRedirect)
    test(_TestCheckRequesterFollowsMaxRedirects)
    test(_TestCheckRequesterRefusesTooManyRedirects)
    test(_TestCheckRequesterMissingLocation301)
    test(_TestCheckRequesterInvalidRedirectLocation)
    test(_TestCheckRequesterRelativeRedirect)
    test(_TestCheckRequesterRefusedRedirectIgnoresParseError)
    test(_TestCheckRequesterFollowedRedirectIgnoresParseError)
    test(_TestJSONRequesterPrematureCloseBeforeStatus)
    test(_TestLinkedRequesterPrematureCloseBeforeStatus)
    test(_TestNoContentRequesterPrematureCloseBeforeStatus)
    test(_TestCheckRequesterPrematureCloseBeforeStatus)
    test(_TestJSONRequesterPrematureCloseMidHeaders)
    test(_TestJSONRequesterPrematureCloseTruncatedBody)
    test(_TestJSONRequesterPrematureCloseIncompleteChunked)
    test(_TestLinkedRequesterPrematureCloseTruncatedBody)
    test(_TestNoContentRequesterPrematureCloseTruncatedBody)
    test(_TestCheckRequesterPrematureCloseTruncatedBody)
    test(_TestJSONRequesterRedirectThenPrematureClose)
    test(_TestLinkedRequesterRedirectThenPrematureClose)
    test(_TestNoContentRequesterRedirectThenPrematureClose)
    test(_TestCheckRequesterRedirectThenPrematureClose)
    test(_TestJSONRequesterCloseDelimitedSuccess)
    test(_TestLinkedRequesterCloseDelimitedSuccess)
    test(_TestNoContentRequesterCloseDelimitedFailure)
    test(_TestNoContentRequester204CloseSingleDelivery)
    test(_TestCheckRequesterCloseDelimited404)
    test(_TestCheckRequester204CloseSingleDelivery)
    test(_TestCheckRequesterCloseDelimited500)
    test(_TestJSONRequesterParseErrorSingleDelivery)
    test(_TestLinkedRequesterParseErrorSingleDelivery)
    test(_TestNoContentRequesterParseErrorSingleDelivery)
    test(_TestCheckRequesterParseErrorSingleDelivery)
    test(_TestMockHTTPListenerBindFailure)
    req.Main.make().tests(test)

class \nodoc\ _TestExtractPaginationLinksNoLinks is UnitTest
  fun name(): String =>
    "extract-pagination-links/no-links"

  fun ref apply(h: TestHelper) ? =>
    (let prev, let next) = _ExtractPaginationLinks("")
    h.assert_is[None](
      None, prev as None, "prev should be None")
    h.assert_is[None](
      None, next as None, "next should be None")

class \nodoc\ _TestExtractPaginationLinksInvalidHeader is UnitTest
  fun name(): String =>
    "extract-pagination-links/invalid-header"

  fun ref apply(h: TestHelper) ? =>
    (let prev, let next) =
      _ExtractPaginationLinks("not a valid link header")
    h.assert_is[None](
      None,
      prev as None,
      "prev should be None for invalid header")
    h.assert_is[None](
      None,
      next as None,
      "next should be None for invalid header")

class \nodoc\ _TestExtractPaginationLinksFirstPage is UnitTest
  fun name(): String =>
    "extract-pagination-links/first-page"

  fun ref apply(h: TestHelper) ? =>
    let link =
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=2>; rel=\"next\", " +
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=5>; rel=\"last\""

    (let prev, let next) = _ExtractPaginationLinks(link)
    h.assert_is[None](
      None, prev as None, "prev should be None")
    h.assert_eq[String](
      "https://api.github.com/repositories/218833512/" +
        "labels?per_page=2&page=2",
      next as String)

class \nodoc\ _TestExtractPaginationLinksLastPage is UnitTest
  fun name(): String =>
    "extract-pagination-links/last-page"

  fun ref apply(h: TestHelper) ? =>
    let link =
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=4>; rel=\"prev\", " +
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=1>; rel=\"first\""

    (let prev, let next) = _ExtractPaginationLinks(link)
    h.assert_eq[String](
      "https://api.github.com/repositories/218833512/" +
        "labels?per_page=2&page=4",
      prev as String)
    h.assert_is[None](
      None, next as None, "next should be None")

class \nodoc\ _TestExtractPaginationLinksBetweenPages is UnitTest
  fun name(): String =>
    "extract-pagination-links/between-pages"

  fun ref apply(h: TestHelper) ? =>
    let link =
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=1>; rel=\"prev\", " +
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=3>; rel=\"next\", " +
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=5>; rel=\"last\", " +
      "<https://api.github.com/repositories/218833512/" +
      "labels?per_page=2&page=1>; rel=\"first\""

    (let prev, let next) = _ExtractPaginationLinks(link)
    h.assert_eq[String](
      "https://api.github.com/repositories/218833512/" +
        "labels?per_page=2&page=1",
      prev as String)
    h.assert_eq[String](
      "https://api.github.com/repositories/218833512/" +
        "labels?per_page=2&page=3",
      next as String)
