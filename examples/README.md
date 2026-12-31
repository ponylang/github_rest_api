# Examples

Examples come in two styles: **functional** (calling operation primitives directly) and **OO** (chaining through `GitHub` and model convenience methods).

Each example has its own `Makefile`. Build with `make ssl=3.0.x` (or the SSL version matching your system), which puts the binary in `build/release/`. Add `config=debug` for a debug build in `build/debug/`. The examples share their build rules in `example.mk`.

## Users

Set `GITHUB_TOKEN` to a personal access token for the `get-authenticated-user` examples and their followers, following, repositories, and starred repositories variants.

| Example | Style | Description |
|---------|-------|-------------|
| `get-user` | Functional | Look up octocat by login with `GetUser` |
| `get-user-oo` | OO | Look up octocat by login with `GitHub.get_user` |
| `get-user-by-id` | Functional | Look up octocat by account ID with `GetUserByID` |
| `get-user-by-id-oo` | OO | Look up octocat by account ID with `GitHub.get_user_by_id` |
| `get-authenticated-user` | Functional | Identify the account for the personal access token in `GITHUB_TOKEN` with `GetAuthenticatedUser` |
| `get-authenticated-user-oo` | OO | Identify the account for the personal access token in `GITHUB_TOKEN` with `GitHub.get_authenticated_user` |
| `get-user-followers` | Functional | List the followers of octocat with `GetUserFollowers` |
| `get-user-followers-oo` | OO | List the followers of octocat with `User.get_followers` |
| `get-user-following` | Functional | List the accounts octocat follows with `GetUserFollowing` |
| `get-user-following-oo` | OO | List the accounts octocat follows with `User.get_following` |
| `get-authenticated-user-followers` | Functional | List the followers of the authenticated user with `GetAuthenticatedUserFollowers` |
| `get-authenticated-user-followers-oo` | OO | List the followers of the authenticated user with `GitHub.get_authenticated_user_followers` |
| `get-authenticated-user-following` | Functional | List the accounts the authenticated user follows with `GetAuthenticatedUserFollowing` |
| `get-authenticated-user-following-oo` | OO | List the accounts the authenticated user follows with `GitHub.get_authenticated_user_following` |
| `get-user-repositories` | Functional | List public repositories for octocat with `GetUserRepositories` |
| `get-user-repositories-oo` | OO | List public repositories for octocat with `User.get_repos` |
| `get-authenticated-user-repositories` | Functional | List repositories for the authenticated user with `GetAuthenticatedUserRepositories` |
| `get-authenticated-user-repositories-oo` | OO | List repositories for the authenticated user with `GitHub.get_authenticated_user_repos` |
| `get-user-starred-repositories` | Functional | List repositories starred by octocat with `GetUserStarredRepositories` |
| `get-user-starred-repositories-oo` | OO | List repositories starred by octocat with `User.get_starred_repos` |
| `get-authenticated-user-starred-repositories` | Functional | List repositories starred by the authenticated user with `GetAuthenticatedUserStarredRepositories` |
| `get-authenticated-user-starred-repositories-oo` | OO | List repositories starred by the authenticated user with `GitHub.get_authenticated_user_starred_repos` |

## Gists

| Example | Style | Description |
|---------|-------|-------------|
| `get-gist` | Functional | Fetch a gist by ID and print its files |
| `get-gist-oo` | OO | Same as `get-gist`, using `GitHub.get_gist()` |
| `create-gist` | Functional | Create a new gist with a single file |
| `create-gist-oo` | OO | Same as `create-gist`, using `GitHub.create_gist()` |
| `list-gists` | Functional | List the authenticated user's gists with pagination |
| `list-gists-oo` | OO | Same as `list-gists`, using `GitHub.get_user_gists()` |
| `gist-comments` | Functional | List comments on a gist with pagination |
| `gist-comments-oo` | OO | Same as `gist-comments`, chaining through `Gist.get_comments()` |
| `star-gist` | Functional | Star a gist and verify it is starred |
| `star-gist-oo` | OO | Same as `star-gist`, chaining through `Gist.star()` |

## Repositories

| Example | Style | Description |
|---------|-------|-------------|
| `get-repository` | Functional | Fetch a repository by owner and name, and handle a failure by its kind |
| `get-repository-oo` | OO | Same as `get-repository`, using `GitHub.get_repo()` |
| `get-repository-languages` | Functional | List language byte counts with `GetRepositoryLanguages` |
| `get-repository-languages-oo` | OO | List language byte counts with `Repository.get_languages` |
| `get-repository-topics` | Functional | List topics with `GetRepositoryTopics` |
| `get-repository-topics-oo` | OO | List topics with `Repository.get_topics` |
| `set-repository-topics` | Functional | Replace all topics with one topic using `SetRepositoryTopics` |
| `set-repository-topics-oo` | OO | Replace all topics with one topic using `Repository.set_topics` |
| `get-repository-content` | Functional | List the files in `examples/get-branch` with `GetRepositoryContent` |
| `get-repository-content-oo` | OO | List the files in `examples/get-branch` with `Repository.get_content` |
| `create-repository-file` | Functional | Create `sample.txt` with `CreateRepositoryFile` |
| `create-repository-file-oo` | OO | Create `sample.txt` with `Repository.create_file` |
| `update-repository-file` | Functional | Replace `sample.txt` with `UpdateRepositoryFile` |
| `update-repository-file-oo` | OO | Replace `sample.txt` with `Repository.update_file` |
| `delete-repository-file` | Functional | Delete `sample.txt` with `DeleteRepositoryFile` |
| `delete-repository-file-oo` | OO | Delete `sample.txt` with `Repository.delete_file` |
| `get-repository-readme` | Functional | Read the preferred README with `GetRepositoryReadme` |
| `get-repository-readme-oo` | OO | Read the preferred README with `Repository.get_readme` |
| `get-repository-license` | Functional | Fetch the license file and metadata with `GetRepositoryLicense` |
| `get-repository-license-oo` | OO | Fetch the license file and metadata with `Repository.get_license` |
| `get-repository-labels` | Functional | List labels for a repository with pagination |
| `get-repository-labels-oo` | OO | List the first page of labels for `ponylang/github_rest_api` with `Repository.get_labels` |
| `get-repository-forks` | Functional | List forks of `ponylang/ponyc` with `GetRepositoryForks` |
| `get-repository-forks-oo` | OO | List forks of `ponylang/ponyc` with `Repository.get_forks` |
| `get-repository-collaborators` | Functional | List collaborator logins and roles with `GetRepositoryCollaborators` |
| `get-repository-collaborators-oo` | OO | List collaborator logins and roles with `Repository.get_collaborators` |
| `check-repository-collaborator` | Functional | Check collaborator status with `CheckRepositoryCollaborator` |
| `check-repository-collaborator-oo` | OO | Check collaborator status with `Repository.is_collaborator` |
| `get-repository-permission` | Functional | Check one account's access with `GetRepositoryPermission` |
| `get-repository-permission-oo` | OO | Check one account's access with `Repository.get_permission` |
| `get-repository-contributors` | Functional | Print logins and commit counts from the first page of contributors to `ponylang/github_rest_api` with `GetRepositoryContributors` |
| `get-repository-contributors-oo` | OO | Print logins and commit counts from the first page of contributors to `ponylang/github_rest_api` with `Repository.get_contributors` |
| `get-repository-assignees` | Functional | List assignees for `ponylang/github_rest_api` with `GetRepositoryAssignees` |
| `get-repository-assignees-oo` | OO | List assignees for `ponylang/github_rest_api` with `Repository.get_assignees` |
| `check-repository-assignee` | Functional | Check whether `SeanTAllen` can be assigned to issues in `ponylang/github_rest_api` with `CheckRepositoryAssignee` |
| `check-repository-assignee-oo` | OO | Check whether `SeanTAllen` can be assigned to issues in `ponylang/github_rest_api` with `Repository.can_assign` |
| `star-repository` | Functional | Star a repository for the authenticated user with `StarRepository` |
| `star-repository-oo` | OO | Star a repository for the authenticated user with `Repository.star` |
| `unstar-repository` | Functional | Unstar a repository for the authenticated user with `UnstarRepository` |
| `unstar-repository-oo` | OO | Unstar a repository for the authenticated user with `Repository.unstar` |
| `check-repository-star` | Functional | Check whether a repository is starred by the authenticated user with `CheckRepositoryStar` |
| `check-repository-star-oo` | OO | Check whether a repository is starred by the authenticated user with `Repository.is_starred` |

Both `get-repository-collaborators` examples print the login and highest role of each collaborator across all pages. Pass `OWNER REPO`. Use an account with write, maintain or admin access. For an organization repository, the account must also belong to the organization. Set `GITHUB_TOKEN` to a fine-grained token with read access to Metadata or a classic token with the `repo` and `read:org` scopes. Treat the output as access information.

The `get-repository-collaborators-oo` example checks that the repository URL matches the owner and repository names, including case. If an empty repository has a null `pushed_at`, the lookup fails. Use the functional example in that case.

Both `check-repository-collaborator` examples check whether GitHub lists an account as a collaborator. Pass `OWNER REPO USERNAME`. The owner of `GITHUB_TOKEN` needs push access to the repository. Set `GITHUB_TOKEN` to a fine-grained token with read access to Metadata or a classic token with the `repo` and `read:org` scopes. A 404 can mean that the account is not a collaborator. GitHub also returns 404 for missing or inaccessible repositories. The OO example checks the repository URL after lookup. Use the exact case of the owner and repository names. If an empty repository has a null `pushed_at`, use the functional example.

Both `get-repository-permission` examples print the base permission and highest role for one account. Set `GITHUB_TOKEN` to a fine-grained token with read access to Metadata. Pass `OWNER REPO USERNAME`. The OO example checks the repository URL after lookup. Use the exact case of the owner and repository names. If an empty repository has a null `pushed_at`, use the functional example.

The `get-repository-languages` and `get-repository-languages-oo` examples list the languages in `ponylang/github_rest_api` without a token. Each line shows a language name and the number of bytes of code in that language. The lines can appear in any order.

The `get-repository-topics` and `get-repository-topics-oo` examples list the topics on `ponylang/ponyc` without a token. They request two names per page and follow `next_page` to print one topic per line.

Both `set-repository-topics` examples **replace all topics with one topic**. Use a disposable repository with an initial commit. The OO example can fail to read an empty repository. Set `GITHUB_TOKEN` to a token with write access to Administration. Pass `OWNER REPO TOPIC replace`. The final word confirms replacement. The OO example checks the repository URL after lookup. Use the exact case of the owner and repository names. Both examples print the names GitHub returns. Check the topics before you retry a failed request.

The content and README examples read `ponylang/github_rest_api` without a token. The content examples list a directory on `main`. The README examples print the path, byte count and encoding of the preferred README on the default branch.

The `get-repository-license` and `get-repository-license-oo` examples read the license file on the default branch of `ponylang/github_rest_api` without a token. They print the path, license key, size in bytes and content encoding.

Both file creation examples **make a real commit**. Use a disposable branch in a test repository. Check that `sample.txt` does not exist at the root of the branch. The examples create that file with `First sample` and a newline.

Set `GITHUB_TOKEN` to a token with write access to Contents. Pass `OWNER REPO BRANCH create`. Use the branch name without `refs/heads/`. The final word confirms creation. The OO example checks the repository URL before writing. Match the case of the owner and repository on GitHub.

Run only one creation example. It prints the commit SHA and the new blob SHA. If the request fails, check the branch before you retry. You can use the blob SHA in the update examples.

Both file update examples **make a real commit**. Use a disposable branch in a test repository. Create a regular file named `sample.txt` at the root of that branch. The examples replace its contents with `Updated sample` and a newline.

Set `GITHUB_TOKEN` to a token with write access to Contents. Use `GetRepositoryContent` on the target branch and check the file before you continue. Pass `OWNER REPO BRANCH BLOB_SHA update`. Use the branch name without `refs/heads/`. Use the 40 hexadecimal digits from `RepositoryFile.sha` for `BLOB_SHA`. The final word confirms replacement. The OO example checks the repository URL before writing. Match the case of the owner and repository on GitHub.

Run only one example. It prints the commit SHA and the new blob SHA. If the request fails, check the branch before you retry.

Both file deletion examples **delete `sample.txt` in a real commit**. Use a disposable branch in a test repository. Check that `sample.txt` at the root of the branch is a regular file you can delete.

Set `GITHUB_TOKEN` to a token with write access to Contents. Pass `OWNER REPO BRANCH BLOB_SHA delete`. Use the branch name without `refs/heads/`. Read the file on that branch with `GetRepositoryContent`. Use the 40 hexadecimal digits from `RepositoryFile.sha` for `BLOB_SHA`. The final word confirms deletion. The OO example checks the repository URL before writing. Match the case of the owner and repository on GitHub.

Run only one deletion example. It prints the commit SHA. If the request fails, check the branch before you retry.

The repository starring examples (`star-repository`, `unstar-repository`, `check-repository-star`, and their `-oo` variants) require `GITHUB_TOKEN` set to a personal access token and take the owner and repository name as positional arguments. `star-repository`, `star-repository-oo`, `unstar-repository`, and `unstar-repository-oo` change real GitHub star state.

## GitHub Packages

| Example | Style | Description |
|---------|-------|-------------|
| `get-organization-packages` | Functional | List the first page of public `ponylang` container packages with `GetOrganizationPackages` |
| `get-organization-package` | Functional | Fetch the `nightly/ponyup-x86-64-unknown-linux` package and print its version count when available with `GetOrganizationPackage` |
| `get-organization-package-versions` | Functional | List IDs and creation dates on the first page of versions with `GetOrganizationPackageVersions` |
| `get-organization-package-versions-oo` | OO | List IDs and creation dates on the first page of versions with `OrganizationPackage.get_versions` |
| `get-organization-package-version` | Functional | Fetch a version by ID and print its name and container tags with `GetOrganizationPackageVersion` |
| `get-organization-package-version-oo` | OO | Fetch a version by ID and print its name and container tags with `OrganizationPackage.get_version` |
| `delete-organization-package` | Functional | Delete a container package and all its versions with `DeleteOrganizationPackage` |
| `delete-organization-package-oo` | OO | Delete a container package and all its versions with `OrganizationPackage.delete` |
| `delete-organization-package-version` | Functional | Delete one container package version with `DeleteOrganizationPackageVersion` |
| `delete-organization-package-version-oo` | OO | Delete one container package version with `OrganizationPackage.delete_version` |

For the read examples, set `GITHUB_TOKEN` to a classic personal access token with the `read:packages` scope.

The four `get-organization-package-version*` examples read from the `ponylang` container package `nightly/ponyup-x86-64-unknown-linux`. Run `get-organization-package-versions` or `get-organization-package-versions-oo` to get a current version ID. Pass that ID as the only argument to `get-organization-package-version` or `get-organization-package-version-oo`.

The deletion examples change real GitHub data. Use only disposable container packages. Set `GITHUB_TOKEN` to a classic personal access token with the `read:packages` and `delete:packages` scopes. You need admin access to the organization and the package. Pass the raw package name, including any slash. Use a version ID from your disposable package.

The OO examples use one token for both requests. Use the exact spelling and case of the organization and package in the GitHub API URL. The examples stop if the URL that GitHub returns differs from the expected URL. To use a separate token for deletion, pass its credentials to the operation primitive.

- To delete one version, pass `ORG NAME VERSION_ID --delete-version` to `delete-organization-package-version` or `delete-organization-package-version-oo`.
- To delete the package and **all its versions**, pass `ORG NAME --delete-package` to `delete-organization-package` or `delete-organization-package-oo`.

## GitHub Actions

| Example | Style | Description |
|---------|-------|-------------|
| `get-repository-workflows` | Functional | List the first page of workflows with `GetRepositoryWorkflows` |
| `get-repository-workflows-oo` | OO | List the first page of workflows with `Repository.get_workflows` |
| `get-workflow` | Functional | Show the PR workflow with `GetWorkflow` |
| `get-workflow-oo` | OO | Show the PR workflow with `Repository.get_workflow` |
| `enable-workflow` | Functional | Enable a workflow with `EnableWorkflow` |
| `enable-workflow-oo` | OO | Enable a workflow with `Workflow.enable` |
| `disable-workflow` | Functional | Disable a workflow with `DisableWorkflow` |
| `disable-workflow-oo` | OO | Disable a workflow with `Workflow.disable` |
| `get-workflow-runs` | Functional | List recent runs of the PR workflow with `GetWorkflowRuns` |
| `get-workflow-runs-oo` | OO | List recent runs of the PR workflow with `Workflow.get_runs` |
| `get-repository-workflow-runs` | Functional | List recent workflow runs with `GetRepositoryWorkflowRuns` |
| `get-repository-workflow-runs-oo` | OO | List recent workflow runs with `Repository.get_workflow_runs` |
| `get-workflow-run` | Functional | Fetch a workflow run by ID with `GetWorkflowRun` |
| `get-workflow-run-oo` | OO | Fetch a workflow run by ID with `Repository.get_workflow_run` |
| `get-workflow-run-attempt` | Functional | Fetch one attempt with `GetWorkflowRunAttempt` |
| `get-workflow-run-attempt-oo` | OO | Fetch one attempt with `WorkflowRun.get_attempt` |
| `rerun-workflow-run` | Functional | Rerun all jobs in a workflow run with `RerunWorkflowRun` |
| `rerun-workflow-run-oo` | OO | Rerun all jobs in a workflow run with `WorkflowRun.rerun` |
| `rerun-workflow-job` | Functional | Rerun one job and its dependent jobs with `RerunWorkflowJob` |
| `rerun-workflow-job-oo` | OO | Rerun one job and its dependent jobs with `Repository.rerun_workflow_job` |
| `rerun-failed-workflow-jobs` | Functional | Rerun the failed jobs and their dependent jobs with `RerunFailedWorkflowJobs` |
| `rerun-failed-workflow-jobs-oo` | OO | Rerun the failed jobs and their dependent jobs with `WorkflowRun.rerun_failed_jobs` |
| `cancel-workflow-run` | Functional | Request cancellation of a workflow run with `CancelWorkflowRun` |
| `cancel-workflow-run-oo` | OO | Request cancellation of a workflow run with `WorkflowRun.cancel` |
| `get-workflow-run-jobs` | Functional | List jobs with `GetWorkflowRunJobs` |
| `get-workflow-run-jobs-oo` | OO | List jobs with `WorkflowRun.get_jobs` |
| `get-workflow-run-attempt-jobs` | Functional | List jobs for one attempt with `GetWorkflowRunAttemptJobs` |
| `get-workflow-run-attempt-jobs-oo` | OO | List jobs for one attempt with `WorkflowRun.get_attempt_jobs` |
| `get-workflow-job` | Functional | Show a job and its steps with `GetWorkflowJob` |
| `get-workflow-job-oo` | OO | Show a job and its steps with `Repository.get_workflow_job` |
| `dispatch-workflow` | Functional | Start a workflow with `DispatchWorkflow` |
| `dispatch-workflow-oo` | OO | Start a workflow with `Repository.dispatch_workflow` |

The read examples use `ponylang/github_rest_api` without a token. The workflow lookup and workflow-specific run examples use the file name `pr.yml`. To use a workflow ID, replace `"pr.yml"` in `main.pony` with the decimal ID in quotes.

Run `get-repository-workflow-runs` or `get-repository-workflow-runs-oo` to see recent run IDs. Pass one of these IDs to `get-workflow-run` or `get-workflow-run-oo`.

To check the result of an earlier attempt, pass `RUN_ID ATTEMPT_NUMBER` to `get-workflow-run-attempt` or `get-workflow-run-attempt-oo`. Use positive decimal numbers without leading zeros. The first attempt is 1. Both examples print the run ID, attempt number, status and conclusion from the returned `WorkflowRunAttempt`.

Pass a run ID to `get-workflow-run-jobs` or `get-workflow-run-jobs-oo`. Each example lists the first page of jobs. Pass a job ID from that page to `get-workflow-job` or `get-workflow-job-oo` to see the step results.

To inspect one attempt after a workflow rerun, pass `RUN_ID ATTEMPT_NUMBER` to `get-workflow-run-attempt-jobs` or `get-workflow-run-attempt-jobs-oo`. Use positive decimal numbers without leading zeros. The first attempt is 1. When available, `WorkflowRun.run_attempt` gives the latest attempt number at the time you fetched the run. Both examples print the first page of jobs for the selected attempt.

The enable and disable examples change a real workflow. Use a test repository and set `GITHUB_TOKEN` to a token with Actions write access. Use `GetRepositoryWorkflows` to find the workflow ID. Check the workflow path before you continue. Pass the ID as a positive decimal number without leading zeros. The final word confirms the change.

- `enable-workflow OWNER REPO WORKFLOW_ID enable` lets the workflow run on future triggers.
- `disable-workflow OWNER REPO WORKFLOW_ID disable` stops future triggers from starting the workflow.

The `-oo` variants take the same arguments. They check the ID and API URL before writing. Match the case of the owner and repository on GitHub.

Both dispatch examples start a real workflow. Run only one of the two examples to avoid starting the workflow twice. Set `GITHUB_TOKEN` to a fine-grained personal access token with Actions write access or a classic token with the `repo` scope. Pass the owner, repository name, workflow file name or decimal ID, and branch or tag name. Choose a workflow that accepts `workflow_dispatch` without required inputs. Each example prints the run ID and a link to the run.

The rerun and cancellation examples change real runs. Set `GITHUB_TOKEN` to a token with write access to Actions. Use a test repository and a workflow you can safely rerun or cancel. Reruns can repeat side effects. Supply the last argument to confirm the operation.

- `rerun-workflow-run OWNER REPO RUN_ID rerun` reruns all jobs.
- `rerun-workflow-job OWNER REPO JOB_ID rerun-job` reruns the selected job and its dependent jobs. Use `GetWorkflowRunJobs` for a run in your test repository. Check the job name before you use `WorkflowJob.id`.
- `rerun-failed-workflow-jobs OWNER REPO RUN_ID rerun-failed-jobs` reruns failed jobs and their dependent jobs.
- `cancel-workflow-run OWNER REPO RUN_ID cancel` requests cancellation.

The `-oo` versions take the same arguments. Use the exact case of the owner and repository names. The `-oo` example for a single job checks the repository URL. The other `-oo` examples check the run URL and ID. Each stops if the lookup returns a different target. All eight examples print GitHub's confirmation or a request error. After a timeout or a lost connection, GitHub may have accepted the request. Check the run before you retry.

## GitHub Actions caches

| Example | Style | Description |
|---------|-------|-------------|
| `get-repository-actions-caches` | Functional | List caches with `GetRepositoryActionsCaches` |
| `get-repository-actions-caches-oo` | OO | List caches with `Repository.get_actions_caches` |
| `delete-actions-cache` | Functional | Delete one cache by ID with `DeleteActionsCache` |
| `delete-actions-cache-oo` | OO | Delete one cache by ID with `Repository.delete_actions_cache` |

The two list examples read the first page of caches in `actions/cache` without a token. They print the cache ID, size in bytes and last access time, largest first. If the repository has no caches, they print `No caches.`

The deletion examples **delete a real cache**. Use a test repository and a disposable cache. Set `GITHUB_TOKEN` to a token with write access to Actions. Call `GetRepositoryActionsCaches(owner, repo, creds)` for the test repository. Check the key, Git ref and version before you use `ActionsCache.id`.

Run one deletion example with `OWNER REPO CACHE_ID delete`. Use a positive decimal ID without leading zeros. The last word confirms deletion. The OO example checks the repository URL. Match the case of the owner and repository on GitHub. If the request fails, list the caches again before you retry.

## Workflow artifacts

| Example | Style | Description |
|---------|-------|-------------|
| `get-workflow-artifact` | Functional | Fetch metadata for one artifact with `GetWorkflowArtifact` |
| `get-workflow-artifact-oo` | OO | Fetch metadata for one artifact with `Repository.get_workflow_artifact` |
| `get-repository-workflow-artifacts` | Functional | List repository artifacts with `GetRepositoryWorkflowArtifacts` |
| `get-repository-workflow-artifacts-oo` | OO | List repository artifacts with `Repository.get_workflow_artifacts` |
| `get-workflow-run-artifacts` | Functional | List artifacts for one run with `GetWorkflowRunArtifacts` |
| `get-workflow-run-artifacts-oo` | OO | List artifacts for one run with `WorkflowRun.get_artifacts` |
| `delete-workflow-artifact` | Functional | Delete an artifact by ID with `DeleteWorkflowArtifact` |
| `delete-workflow-artifact-oo` | OO | Delete an artifact by ID with `Repository.delete_workflow_artifact` |

The six `get-` examples read the first page of a list or one artifact from `ponylang/ponyc` without a token. Run `get-repository-workflow-artifacts` first. Each line shows the artifact ID, run ID, size in bytes, expiration time and name. A dash means the run ID is unavailable.

Pass a run ID to `get-workflow-run-artifacts` or its OO version. Pass an artifact ID to `get-workflow-artifact` or its OO version. Use recent IDs because artifacts expire. The lookup examples fetch metadata only.

The `delete-workflow-artifact` and `delete-workflow-artifact-oo` examples permanently delete an artifact. Use a test repository and a disposable artifact. Set `GITHUB_TOKEN` to a token with write access to Actions. Call `GetRepositoryWorkflowArtifacts(owner, repo, creds)` for your test repository. Check the artifact name and run before you use `WorkflowArtifact.id`.

Pass `OWNER REPO ARTIFACT_ID delete`. The final argument `delete` confirms deletion. Use a positive decimal ID without leading zeros. Match the case of the owner and repository names. The OO example stops if the repository URL differs from the expected URL.

## Repository dispatch

| Example | Style | Description |
|---------|-------|-------------|
| `create-repository-dispatch` | Functional | Send an event with `CreateRepositoryDispatch` |
| `create-repository-dispatch-oo` | OO | Send an event with `Repository.create_dispatch` |

Both examples send a real `repository_dispatch` event without a client payload. One event can trigger multiple workflows or webhooks. Run only one example. Set `GITHUB_TOKEN` to a fine-grained token with Contents write access or a classic token with the `repo` scope. Pass the owner, repository name and event type. Check for delivery before retrying.

## Issues

| Example | Style | Description |
|---------|-------|-------------|
| `create-issue` | Functional | Create an issue with `CreateIssue` |
| `create-issue-oo` | OO | Create an issue with `Repository.create_issue` |
| `update-issue` | Functional | Change an issue title with `UpdateIssue` |
| `update-issue-oo` | OO | Change an issue title with `Issue.update` |
| `lock-issue` | Functional | Lock an issue or pull request conversation with `LockIssue` |
| `lock-issue-oo` | OO | Lock an issue or pull request conversation with `Issue.lock` |
| `unlock-issue` | Functional | Unlock an issue or pull request conversation with `UnlockIssue` |
| `unlock-issue-oo` | OO | Unlock an issue or pull request conversation with `Issue.unlock` |
| `add-issue-assignees` | Functional | Assign a user to an issue or pull request with `AddIssueAssignees` |
| `add-issue-assignees-oo` | OO | Assign a user to an issue or pull request with `Issue.add_assignees` |
| `remove-issue-assignees` | Functional | Remove an assignee from an issue or pull request with `RemoveIssueAssignees` |
| `remove-issue-assignees-oo` | OO | Remove an assignee from an issue or pull request with `Issue.remove_assignees` |
| `get-issue` | Functional | Fetch an issue with `GetIssue` and print `Issue.number` and `Issue.id` |
| `get-issue-oo` | OO | Same as `get-issue`, chaining through `Repository.get_issue()` |
| `get-organization-issue-fields` | Functional | List issue fields and choices with `GetOrganizationIssueFields` |
| `get-organization-issue-fields-oo` | OO | List issue fields and choices with `GitHub.get_org_issue_fields` |
| `get-issue-events` | Functional | Show label changes with `GetIssueEvents` |
| `get-issue-events-oo` | OO | Show label changes with `Issue.get_events` |
| `get-issue-field-values` | Functional | Read selected options with `GetIssueFieldValues` |
| `get-issue-field-values-oo` | OO | Read selected options with `Issue.get_field_values` |
| `update-issue-field-value` | Functional | Set one issue field with `UpdateIssueFieldValue` |
| `update-issue-field-value-oo` | OO | Set one issue field with `Issue.update_field_value` |
| `delete-issue-field-value` | Functional | Clear one field on an issue with `DeleteIssueFieldValue` |
| `delete-issue-field-value-oo` | OO | Clear one field on an issue with `Issue.delete_field_value` |
| `get-issues` | Functional | List issues in a repository with sort, direction, and filter options |
| `get-issues-oo` | OO | Same as `get-issues`, chaining through `Repository.get_issues()` |
| `get-parent-issue` | Functional | Fetch the parent of a sub-issue with `GetParentIssue` |
| `get-parent-issue-oo` | OO | Fetch the parent with `Issue.get_parent_issue` |
| `get-sub-issues` | Functional | List direct sub-issues with `GetSubIssues` |
| `get-sub-issues-oo` | OO | List direct sub-issues with `Issue.get_sub_issues` |
| `add-sub-issue` | Functional | Attach a child with `AddSubIssue` |
| `add-sub-issue-oo` | OO | Attach a child with `Issue.add_sub_issue` |
| `remove-sub-issue` | Functional | Detach a child with `RemoveSubIssue` |
| `remove-sub-issue-oo` | OO | Detach a child with `Issue.remove_sub_issue` |
| `reprioritize-sub-issue` | Functional | Move a sub-issue with `ReprioritizeSubIssue` |
| `reprioritize-sub-issue-oo` | OO | Move a sub-issue with `Issue.reprioritize_sub_issue` |
| `get-issue-blockers` | Functional | List issues that block an issue with `GetIssueBlockers` |
| `get-issue-blockers-oo` | OO | List issues that block an issue with `Issue.get_blockers` |
| `add-issue-blocker` | Functional | Add a blocker with `AddIssueBlocker` |
| `add-issue-blocker-oo` | OO | Add a blocker with `Issue.add_blocker` |
| `remove-issue-blocker` | Functional | Remove a blocker with `RemoveIssueBlocker` |
| `remove-issue-blocker-oo` | OO | Remove a blocker with `Issue.remove_blocker` |
| `get-blocked-issues` | Functional | List issues blocked by an issue with `GetBlockedIssues` |
| `get-blocked-issues-oo` | OO | List issues blocked by an issue with `Issue.get_blocked_issues` |
| `get-issue-comments` | Functional | List comments on an issue with pagination |
| `get-issue-comments-oo` | OO | Same as `get-issue-comments`, chaining through `Issue.get_comments()` |
| `create-issue-comment` | Functional | Create a comment on an issue |
| `create-issue-comment-oo` | OO | Same as `create-issue-comment`, chaining through `Issue.create_comment()` |
| `search-issues` | Functional | Search issues across repositories with pagination |
| `get-issue-comment` | Functional | Fetch one conversation comment by ID with `GetIssueComment` |
| `get-issue-comment-oo` | OO | Fetch one conversation comment by ID with `Repository.get_issue_comment` |
| `get-repository-issue-events` | Functional | List recent issue events with `GetRepositoryIssueEvents` |
| `get-repository-issue-events-oo` | OO | List recent issue events with `Repository.get_issue_events` |
| `get-repository-issue-comments` | Functional | List recent issue and pull request comments with `GetRepositoryIssueComments` |
| `get-repository-issue-comments-oo` | OO | List recent issue and pull request comments with `Repository.get_issue_comments` |
| `update-issue-comment` | Functional | Replace the text of an existing comment with `UpdateIssueComment` |
| `update-issue-comment-oo` | OO | Replace the text of an existing comment with `IssueComment.update` |
| `delete-issue-comment` | Functional | Permanently delete a comment with `DeleteIssueComment` |
| `delete-issue-comment-oo` | OO | Permanently delete a comment with `IssueComment.delete` |

The `get-parent-issue` and `get-parent-issue-oo` examples print the URL of the parent of `dotnet/runtime` issue #140005 without a token. If the issue no longer has a parent, GitHub can return 404.

The `get-organization-issue-fields` and `get-organization-issue-fields-oo` examples print each `ponylang` field ID and name followed by its choices. The output can include restricted fields. Set `GITHUB_TOKEN` to a fine-grained token with read access to Issue Fields for the organization or a classic token with `read:org`.

The `get-repository-issue-events` and `get-repository-issue-events-oo` examples request the first five issue and pull request events for `ponylang/github_rest_api` without a token. They print the timestamp, login, event name and issue number. A question mark means GitHub did not supply the issue.

The `get-issue-events` and `get-issue-events-oo` examples read the history of [pull request #363](https://github.com/ponylang/github_rest_api/pull/363) without a token. They request five events per page and follow `next_page`. For each label change, they print the timestamp, login, action and label name.

The `get-issue-field-values` and `get-issue-field-values-oo` examples read `ponylang/ponyc` issue #7755 without a token. They print each single-select option with its field name or ID. If no single-select options are available, they print nothing. They request one field per page and follow `next_page`, but GitHub can return more fields than requested.

The `update-issue-field-value` and `update-issue-field-value-oo` examples change a single-select field on a real issue. GitHub sends notifications. Use an organization-owned test repository where you have push access. Set `GITHUB_TOKEN` to a token with Issues write access.

Look up the field ID and option name with `GetOrganizationIssueFields(owner, creds)` for the organization that owns the test repository. If you use the `get-organization-issue-fields` example, replace `"ponylang"` with your organization and rebuild the example first. The lookup needs the separate read permission described above.

Run one of the following commands. Replace the uppercase arguments and keep the final `update` to confirm the write.

```sh
build/release/update-issue-field-value OWNER REPO ISSUE_NUMBER FIELD_ID "OPTION_NAME" update
build/release/update-issue-field-value-oo OWNER REPO ISSUE_NUMBER FIELD_ID "OPTION_NAME" update
```

Each example prints the number of field values GitHub returned. The OO example checks that the issue number and repository URL match the request before writing. Use the exact case of the owner and repository names.

The `delete-issue-field-value` and `delete-issue-field-value-oo` examples clear one field on a real issue. GitHub sends notifications. Use a test repository where you have push access. Set `GITHUB_TOKEN` to a token with Issues write access. Check the current value with `GetIssueFieldValues` for the target issue. Use `IssueFieldValue.issue_field_id` for `FIELD_ID`. Use positive decimal numbers without leading zeros for `ISSUE_NUMBER` and `FIELD_ID`.

Run one command. Replace the uppercase arguments and keep the final `delete` to confirm the deletion. The OO example checks the exact case of the owner and repository names and the issue number before writing.

```sh
build/release/delete-issue-field-value OWNER REPO ISSUE_NUMBER FIELD_ID delete
build/release/delete-issue-field-value-oo OWNER REPO ISSUE_NUMBER FIELD_ID delete
```

Both examples print a confirmation on success. Check the current value before retrying a failed command. A retry can remove a newer value.

The `get-sub-issues` and `get-sub-issues-oo` examples list the direct sub-issues of `dotnet/runtime` issue #140004 without a token. They request one item per page and follow `next_page`. Each line shows a sub-issue URL. If the parent has no sub-issues, the examples print nothing.

The `add-sub-issue` and `remove-sub-issue` examples and their `-oo` variants change real issue relationships. Use two issues in a public test repository. Set `GITHUB_TOKEN` to a token with Issues write permission. Run `get-issue` for the child and copy the value labeled `ID`. Pass `OWNER REPO PARENT_NUMBER CHILD_ID` followed by `add` or `remove` to confirm the change. Use the exact case of the owner and repository names. The `-oo` variants check the parent's repository URL and number before writing.

The add examples leave `replace_parent` false. The remove examples detach the child and keep both issues. Each example prints the issue URL from the response. Check the parent's sub-issues before you retry a failed request.

The `reprioritize-sub-issue` and `reprioritize-sub-issue-oo` examples change the order of real sub-issues and can trigger notifications. Use a parent with two children in a public test repository. Set `GITHUB_TOKEN` to a token with Issues write permission. Run `get-issue` for each child and copy the value labeled `ID`.

Pass `OWNER REPO PARENT_NUMBER CHILD_ID before SIBLING_ID move` to move the first child before the second. Substitute `after` to move it after the second. Use the exact case of the owner and repository names. The `-oo` example checks the parent's repository URL and number before writing. Both examples print the issue URL from the response. Check the order before retrying a failed request.

The `get-issue-blockers` and `get-issue-blockers-oo` examples list the issues that block `corekraft/kore` issue #9384 without a token. They request five items per page and follow `next_page`. Each line shows a blocker URL. If the issue has no blockers, the examples print nothing.

The `add-issue-blocker` and `remove-issue-blocker` examples and their `-oo` variants change real issue dependencies. Adding or removing a blocker can trigger notifications. Run only one example for each change. Use two issues in a public test repository. Set `GITHUB_TOKEN` to a token with Issues write permission. Run `get-issue` for the blocking issue and copy the value labeled `ID`.

Pass `OWNER REPO ISSUE_NUMBER BLOCKER_ID` followed by `add` or `remove` to confirm the change. Use the number of the blocked issue for `ISSUE_NUMBER`. Use the exact case of the owner and repository names. The `-oo` variants check the blocked issue's repository URL and number before writing. Each example prints the issue URL from the response. Check the blockers before you retry a failed request.

Without a token, the `get-blocked-issues` and `get-blocked-issues-oo` examples list the issues that `corekraft/kore` issue #9380 blocks. They request one item per page and follow `next_page`. Each line shows a blocked issue URL. If the issue blocks no issues, the examples print nothing.

The issue creation and update examples change real GitHub data. Set `GITHUB_TOKEN` to a personal access token with write access. For `create-issue` and `create-issue-oo`, pass the owner, repository name, title, and body as positional arguments. For `update-issue` and `update-issue-oo`, pass the owner, repository name, issue number, and replacement title. A pull request number changes that pull request’s title.

The lock and unlock examples change who can comment on a real issue or pull request. Use a repository where you have push access. Set `GITHUB_TOKEN` to a personal access token with write access to Issues or Pull requests. Pass the owner, repository name, number and the word `lock` or `unlock` to confirm the operation. The lock examples use `resolved` as the reason. The OO examples check that the repository URL and number match the input exactly. Use the same case as GitHub.

The assignee examples change real assignments. Use a repository where you have push access. Set `GITHUB_TOKEN` to a personal access token with write access to Issues or Pull requests. Pass the owner, repository name, issue or pull request number, and one login. Use the exact case of the owner and repository names. The `-oo` examples check the repository URL and issue number after lookup. They stop if either differs. Check the returned list. GitHub can ignore a change.

The comment update and delete examples change real comments. Set `GITHUB_TOKEN` to a personal access token with write access. Pass the owner, repository name, and comment ID as positional arguments. For updates, pass the replacement text as the fourth argument. Use the comment ID from the end of the comment’s API URL. In the links that the list examples print, the comment ID follows `#issuecomment-`.

## Pull Requests

| Example | Style | Description |
|---------|-------|-------------|
| `create-pull-request` | Functional | Open a pull request with `CreatePullRequest` |
| `create-pull-request-oo` | OO | Open a pull request with `Repository.create_pull_request` |
| `update-pull-request` | Functional | Change a pull request title with `UpdatePullRequest` |
| `update-pull-request-oo` | OO | Change a pull request title with `PullRequest.update` |
| `get-repository-pull-requests` | Functional | List open pull requests that target main with `GetRepositoryPullRequests` |
| `get-repository-pull-requests-oo` | OO | List the same pull requests with `Repository.get_pull_requests` |
| `get-pull-request` | Functional | Fetch a pull request by number |
| `get-pull-request-oo` | OO | Same as `get-pull-request`, chaining through `Repository.get_pull_request()` |
| `get-pull-request-files` | Functional | List the status and name of each file returned by `GetPullRequestFiles` across all pages |
| `get-pull-request-files-oo` | OO | Same as `get-pull-request-files`, chaining through `PullRequest.get_files()` |
| `get-pull-request-commits` | Functional | List commits on `ponylang/github_rest_api` pull request #274 with `GetPullRequestCommits` |
| `get-pull-request-commits-oo` | OO | List the same commits with `PullRequest.get_commits` |
| `get-pull-request-comments-oo` | OO | Read conversation comments with `PullRequest.get_comments` |
| `create-pull-request-comment-oo` | OO | Post a conversation comment with `PullRequest.create_comment` |
| `check-pull-request-merged` | Functional | Check whether `ponylang/github_rest_api` pull request #272 has been merged with `CheckPullRequestMerged` |
| `check-pull-request-merged-oo` | OO | Check whether `ponylang/github_rest_api` pull request #272 has been merged with `PullRequest.is_merged` |
| `update-pull-request-branch` | Functional | Merge the base tip into the pull request branch with `UpdatePullRequestBranch` |
| `update-pull-request-branch-oo` | OO | Merge the base tip into the pull request branch with `PullRequest.update_branch` |
| `merge-pull-request` | Functional | Squash a pull request with `MergePullRequest` |
| `merge-pull-request-oo` | OO | Squash a pull request with `PullRequest.merge` |

The branch update examples ask GitHub to merge the base tip into a real pull request branch. Run only one. Set `GITHUB_TOKEN` to a token with write access to Pull requests. Pass `OWNER REPO NUMBER EXPECTED_HEAD_SHA`. Supply the full 40-digit hexadecimal head SHA you reviewed. GitHub rejects a changed head. Use the exact case of the owner and repository names. The `-oo` example checks the returned pull request URL and number before the write. Check the branch before you retry.

The merge examples merge a real pull request into its base branch. Run only one of the two examples. Set `GITHUB_TOKEN` to a personal access token with write access. Pass the owner, repository name, pull request number and the head SHA you reviewed. GitHub rejects a different head. The repository must allow squash merges.

The pull request creation and update examples write to GitHub. Set `GITHUB_TOKEN` to a personal access token with write access. For `create-pull-request` and `create-pull-request-oo`, pass the owner, repository name, title, source branch, and target branch as positional arguments. For `update-pull-request` and `update-pull-request-oo`, pass the owner, repository name, pull request number, and replacement title.

The functional examples `get-issue-comments` and `create-issue-comment` also work with pull request numbers. The `create-pull-request-comment-oo` example posts a real comment. Set `GITHUB_TOKEN` to a personal access token with write access. Pass the owner, repository name, pull request number, and comment text as positional arguments.

## Pull Request Reviewers

| Example | Style | Description |
|---------|-------|-------------|
| `get-requested-reviewers` | Functional | Fetch outstanding review requests with `GetRequestedReviewers` |
| `get-requested-reviewers-oo` | OO | Fetch outstanding review requests with `PullRequest.get_requested_reviewers` |
| `request-pull-request-reviewers` | Functional | Request a review from one user with `RequestPullRequestReviewers` |
| `request-pull-request-reviewers-oo` | OO | Request a review from one user with `PullRequest.request_reviewers` |
| `rerequest-pull-request-reviewers` | Functional | Request another review from one user with `RerequestPullRequestReviewers` |
| `rerequest-pull-request-reviewers-oo` | OO | Request another review from one user with `PullRequest.rerequest_reviewers` |
| `remove-requested-reviewers` | Functional | Withdraw a review request for one user with `RemoveRequestedReviewers` |
| `remove-requested-reviewers-oo` | OO | Withdraw a review request for one user with `PullRequest.remove_requested_reviewers` |

Both read examples list outstanding reviewers on `ponylang/ponyc` pull request #5787. The other six examples change real review requests. Requests and repeat requests send notifications. Run only one example for the change you want. Set `GITHUB_TOKEN` to a personal access token with write access. Pass the owner, repository name, pull request number and one user login.

## Pull Request Reviews

| Example | Style | Description |
|---------|-------|-------------|
| `get-pull-request-reviews` | Functional | List the first page of reviews on `ponylang/ponyc` pull request #5787 with `GetPullRequestReviews` |
| `get-pull-request-reviews-oo` | OO | List the first page of reviews on `ponylang/ponyc` pull request #5787 with `PullRequest.get_reviews` |
| `get-pull-request-review` | Functional | Fetch review 5612643745 and print the reviewer and state with `GetPullRequestReview` |
| `get-pull-request-review-oo` | OO | Fetch review 5612643745 and print the reviewer and state with `PullRequest.get_review` |
| `get-pull-request-review-comments-for-review` | Functional | List the first page of inline comments for review 5612643745 with `GetPullRequestReviewCommentsForReview` |
| `get-pull-request-review-comments-for-review-oo` | OO | List the first page of inline comments for review 5612643745 with `PullRequestReview.get_comments` |
| `create-pull-request-review` | Functional | Post a new review at a specific commit with `CreatePullRequestReview` |
| `create-pull-request-review-oo` | OO | Post a new review at a specific commit with `PullRequest.create_review` |
| `submit-pull-request-review` | Functional | Submit a pending review and its inline comments with `SubmitPullRequestReview` |
| `submit-pull-request-review-oo` | OO | Submit a pending review and its inline comments with `PullRequestReview.submit` |
| `update-pull-request-review` | Functional | Replace a review summary with `UpdatePullRequestReview` |
| `update-pull-request-review-oo` | OO | Replace a review summary with `PullRequestReview.update` |
| `dismiss-pull-request-review` | Functional | Dismiss a review with `DismissPullRequestReview` |
| `dismiss-pull-request-review-oo` | OO | Dismiss a review with `PullRequestReview.dismiss` |
| `delete-pending-pull-request-review` | Functional | Discard a pending review with `DeletePendingPullRequestReview` |
| `delete-pending-pull-request-review-oo` | OO | Discard a pending review with `PullRequestReview.delete` |

The create and submit examples publish real reviews on GitHub. Run only one example per review. Set `GITHUB_TOKEN` to a personal access token with write access. Both pairs use `CommentOnReview`.

- For `create-pull-request-review` and `create-pull-request-review-oo`, pass the owner, repository name, pull request number, reviewed commit SHA and summary.
- For `submit-pull-request-review` and `submit-pull-request-review-oo`, pass the owner, repository name, pull request number, pending review ID and summary. This also publishes the pending inline comments.

The update examples replace a real review summary on GitHub. Set `GITHUB_TOKEN` to a token with write access to pull requests. Pass the owner, repository name, pull request number, review ID and a nonempty summary. Use positive decimal numbers without leading zeros. The OO example checks the review ID and pull request URL before it writes. Match the case of the owner and repository on GitHub.

Use public sample text. Shell history and process listings can expose the summary. Quote it if it contains spaces. Inline comments stay unchanged.

The dismissal examples **dismiss a real review**. This can change whether the pull request can merge. Use a test repository and set `GITHUB_TOKEN` to a token with write access to pull requests. On a protected branch, check that you can dismiss reviews. Use `GetPullRequestReviews` to find the review and check its author and state.

Pass `OWNER REPO PULL_NUMBER REVIEW_ID MESSAGE dismiss`. Use positive decimal numbers without leading zeros. Give a nonempty reason. Quote it if it contains spaces. Use public sample text because shell history and process listings can expose it. The final word confirms dismissal. The OO example checks the review ID and pull request URL before writing. Match the case of the owner and repository on GitHub.

The delete examples **delete a real pending review**. Use a disposable review. GitHub does not allow deletion of a submitted review. Set `GITHUB_TOKEN` to a token with write access to pull requests. Call `GetPullRequestReviews` with your credentials for the target pull request. Check that the review belongs to you and its state is `PENDING`. Use `review.id` as `REVIEW_ID`.

Pass `OWNER REPO PULL_NUMBER REVIEW_ID delete`. The final word confirms deletion. Use positive decimal numbers without leading zeros. The OO example checks the review ID and pull request URL before deletion. Match the case of the owner and repository on GitHub.

## Pull Request Review Comments

| Example | Style | Description |
|---------|-------|-------------|
| `get-repository-pull-request-review-comments` | Functional | List recent pull request review comments in `ponylang/ponyc` with `GetRepositoryPullRequestReviewComments` |
| `get-repository-pull-request-review-comments-oo` | OO | List the same review comments with `Repository.get_pull_request_review_comments` |
| `get-pull-request-review-comments` | Functional | List inline review comments on `ponylang/ponyc` pull request #5787 with `GetPullRequestReviewComments` |
| `get-pull-request-review-comments-oo` | OO | List the same review comments with `PullRequest.get_review_comments` |
| `get-pull-request-review-comment` | Functional | Fetch review comment 4364777476 on `ponylang/ponyc` with `GetPullRequestReviewComment` |
| `get-pull-request-review-comment-oo` | OO | Fetch the same review comment with `Repository.get_pull_request_review_comment` |
| `create-pull-request-review-comment` | Functional | Create an inline review comment on a pull request with `CreatePullRequestReviewComment` |
| `create-pull-request-review-comment-oo` | OO | Create an inline review comment with `PullRequest.create_review_comment` |
| `create-pull-request-review-comment-reply` | Functional | Reply to a top-level pull request review comment with `CreatePullRequestReviewCommentReply` |
| `create-pull-request-review-comment-reply-oo` | OO | Reply to a fetched review comment with `PullRequestReviewComment.reply` |
| `update-pull-request-review-comment` | Functional | Replace the text of an existing pull request review comment with `UpdatePullRequestReviewComment` |
| `update-pull-request-review-comment-oo` | OO | Replace the text of a fetched review comment with `PullRequestReviewComment.update` |
| `delete-pull-request-review-comment` | Functional | Permanently delete a pull request review comment with `DeletePullRequestReviewComment` |
| `delete-pull-request-review-comment-oo` | OO | Permanently delete a fetched review comment with `PullRequestReviewComment.delete` |

The create, reply, update, and delete pull request review comment examples change real GitHub data. Set `GITHUB_TOKEN` to a personal access token with write access. For `create-pull-request-review-comment` and `create-pull-request-review-comment-oo`, pass the owner, repository name, pull request number, commit SHA, file path, file line number on the right side of the diff at that commit, and comment text as positional arguments. For `create-pull-request-review-comment-reply`, pass the owner, repository name, pull request number, top-level comment ID, and reply text. `create-pull-request-review-comment-reply-oo` takes the owner, repository name, top-level comment ID, and reply text. For `update-pull-request-review-comment` and `update-pull-request-review-comment-oo`, pass the owner, repository name, comment ID, and replacement text. For `delete-pull-request-review-comment` and `delete-pull-request-review-comment-oo`, pass the owner, repository name, and comment ID.

## Commits

| Example | Style | Description |
|---------|-------|-------------|
| `get-commit` | Functional | Fetch a commit by SHA and list its changed files with pagination |
| `get-commit-oo` | OO | Same as `get-commit`, chaining through `Repository.get_commit()` |
| `get-repository-commits` | Functional | List recent commits in `ponylang/github_rest_api` with `GetRepositoryCommits` |
| `get-repository-commits-oo` | OO | List the same commits with `Repository.get_commits` |
| `compare-commits` | Functional | Compare two revisions of `ponylang/github_rest_api` with `CompareCommits` and print the status, file count and first page of commit SHAs |
| `compare-commits-oo` | OO | Compare the same revisions with `Repository.compare_commits` |
| `get-commit-summary-commit-oo` | OO | Fetch the full `Commit` and changed file count for a listed commit with `CommitSummary.get_commit` |
| `get-commit-summary-pull-requests-oo` | OO | List pull requests associated with a listed commit with `CommitSummary.get_pull_requests` |
| `get-commit-pull-requests` | Functional | Show pull requests for a commit and their merge timestamps with `GetCommitPullRequests` |
| `get-commit-pull-requests-oo` | OO | Show the same pull requests and merge timestamps with `Commit.get_pull_requests` |

## Commit statuses

| Example | Style | Description |
|---------|-------|-------------|
| `get-commit-statuses` | Functional | List status reports with `GetCommitStatuses` |
| `get-commit-statuses-oo` | OO | List status reports with `Commit.get_statuses` |
| `get-commit-summary-statuses-oo` | OO | List status reports with `CommitSummary.get_statuses` |
| `get-combined-commit-status` | Functional | Fetch the combined status with `GetCombinedCommitStatus` |
| `get-combined-commit-status-oo` | OO | Fetch the combined status with `Commit.get_combined_status` |
| `get-commit-summary-combined-status-oo` | OO | Fetch the combined status with `CommitSummary.get_combined_status` |
| `create-commit-status` | Functional | Post a report with `CreateCommitStatus` |
| `create-commit-status-oo` | OO | Post a report with `Repository.create_commit_status` |

The read examples use a public commit in `kubernetes/kubernetes` without a token. The history examples print the first page of reports, including earlier reports for the same context. The combined examples print the overall state and context count, then the first page of the latest reports. GitHub tracks check runs separately.

Both write examples post a real status that can affect whether a pull request can merge. Run only one example. Use a test repository where you have push access and a separate context. Set `GITHUB_TOKEN` to a fine-grained token with Commit statuses write access or a classic token with the `repo:status` scope. The OO example also needs permission to read the repository metadata. Pass the owner, repository name, commit SHA, context and state (`pending`, `success`, `failure` or `error`). Check the history before retrying.

## Check runs

| Example | Style | Description |
|---------|-------|-------------|
| `get-commit-check-runs` | Functional | List checks for a commit with `GetCommitCheckRuns` |
| `get-commit-check-runs-oo` | OO | List the same checks with `Commit.get_check_runs` |
| `get-commit-summary-check-runs-oo` | OO | List checks for a listed commit with `CommitSummary.get_check_runs` |
| `get-commit-check-suites` | Functional | List suites with `GetCommitCheckSuites` |
| `get-commit-check-suites-oo` | OO | List suites with `Commit.get_check_suites` |
| `get-commit-summary-check-suites-oo` | OO | List suites with `CommitSummary.get_check_suites` |
| `get-check-run` | Functional | Fetch a check run by ID with `GetCheckRun` |
| `get-check-run-oo` | OO | Fetch a check run by ID with `Repository.get_check_run` |
| `get-check-suite` | Functional | Fetch one suite by ID with `GetCheckSuite` |
| `get-check-suite-oo` | OO | Fetch one suite with `Repository.get_check_suite` |
| `get-check-suite-runs` | Functional | List checks in a suite with `GetCheckSuiteRuns` |
| `get-check-suite-runs-oo` | OO | List checks in a suite with `Repository.get_check_suite_runs` |
| `get-check-run-annotations` | Functional | List diagnostics for one check run with `GetCheckRunAnnotations` |
| `get-check-run-annotations-oo` | OO | List diagnostics with `Repository.get_check_run_annotations` |

The three commit check run examples print the first page of checks for a commit in `ponylang/github_rest_api`. If the example prints “No check runs”, replace the SHA in its `main.pony` with a recent commit SHA that has checks in this repository. Pass a check run ID from that page to `get-check-run` or `get-check-run-oo`. These examples use public data without a token.

Pass the same ID to `get-check-run-annotations` or `get-check-run-annotations-oo`. Both examples print the path, start line and message for each diagnostic on the first page. A check run can have no annotations.

The three commit check suite examples print the first page of suites for a public commit in `ponylang/github_rest_api` without a token. Each line shows the suite ID, status, conclusion and number of latest check runs. If the examples print “No check suites”, use a recent commit SHA with checks in the same repository.

Pass one suite ID to `get-check-suite` or `get-check-suite-oo` to refresh the status, conclusion and latest run count for that suite. Both examples use the public repository without a token.

Pass one suite ID to `get-check-suite-runs` or `get-check-suite-runs-oo`. Both examples print the first page of checks in that suite without a token.

## Branches and Tags

| Example | Style | Description |
|---------|-------|-------------|
| `get-repository-branches` | Functional | List branches in `ponylang/github_rest_api` with `GetRepositoryBranches` |
| `get-repository-branches-oo` | OO | List the same branches with `Repository.get_branches` |
| `get-branch` | Functional | Fetch the `main` branch of `ponylang/github_rest_api` with `GetBranch` |
| `get-branch-oo` | OO | Fetch the `main` branch with `Repository.get_branch` |
| `get-branch-commit-oo` | OO | Fetch the tip commit of `main` with `Branch.get_commit` |
| `get-repository-tags` | Functional | List tags in `ponylang/github_rest_api` with `GetRepositoryTags` |
| `get-repository-tags-oo` | OO | List the same tags with `Repository.get_tags` |
| `get-tag-commit-oo` | OO | Fetch the commit for the first listed tag with `Tag.get_commit` |
| `get-git-tree` | Functional | List paths recursively with `GetGitTree` |
| `get-git-tree-oo` | OO | List paths recursively with `Repository.get_git_tree` |
| `get-git-tag` | Functional | Read the annotated tag `0.16.0` with `GetGitTag` |
| `get-git-tag-oo` | OO | Read the annotated tag `0.16.0` with `Repository.get_git_tag` |
| `get-git-blob` | Functional | Read the README blob with `GetGitBlob` |
| `get-git-blob-oo` | OO | Read the same blob with `Repository.get_git_blob` |
| `get-git-commit` | Functional | Read a merge commit with `GetGitCommit` |
| `get-git-commit-oo` | OO | Read the same merge with `Repository.get_git_commit` |
| `get-git-reference` | Functional | Look up the target of `tags/0.16.0` with `GetGitReference` |
| `get-git-reference-oo` | OO | Look up the target of `tags/0.16.0` with `Repository.get_git_reference` |
| `get-matching-git-references` | Functional | List branch references with `GetMatchingGitReferences` |
| `get-matching-git-references-oo` | OO | List branch references with `Repository.get_matching_git_references` |
| `create-git-commit` | Functional | Create a commit with `CreateGitCommit` |
| `create-git-commit-oo` | OO | Create a commit with `Repository.create_git_commit` |
| `create-git-tree` | Functional | Store two files in a tree with `CreateGitTree` |
| `create-git-tree-oo` | OO | Create the same tree with `Repository.create_git_tree` |
| `create-git-blob` | Functional | Store a blob with `CreateGitBlob` |
| `create-git-blob-oo` | OO | Store a blob with `Repository.create_git_blob` |
| `create-git-tag` | Functional | Create a tag object for a commit with `CreateGitTag` |
| `create-git-tag-oo` | OO | Create a tag object for a commit with `Repository.create_git_tag` |
| `create-git-reference` | Functional | Create a branch with `CreateGitReference` |
| `create-git-reference-oo` | OO | Create a branch with `Repository.create_git_reference` |
| `update-git-reference` | Functional | Fast-forward a branch with `UpdateGitReference` |
| `update-git-reference-oo` | OO | Fast-forward a branch with `Repository.update_git_reference` |
| `delete-git-reference` | Functional | Delete a branch with `DeleteGitReference` |
| `delete-git-reference-oo` | OO | Delete a branch with `Repository.delete_git_reference` |

The `get-git-tree` and `get-git-tree-oo` examples list the paths on `main` in `ponylang/github_rest_api`. They print each entry’s mode, object kind and path. They stop with an error if GitHub truncates the listing.

The `get-git-tag`, `get-git-reference` and `get-matching-git-references` examples and their `-oo` versions read `ponylang/github_rest_api`. For an annotated tag, the Git reference points to a tag object. Pass that object’s SHA to `GetGitTag`. The `get-repository-tags` example prints the commit SHA.

The `get-git-blob` and `get-git-blob-oo` examples find `README.md` in the root directory of `ponylang/github_rest_api`. They fetch the blob by SHA and print the SHA, byte count and encoding.

The `get-git-commit` and `get-git-commit-oo` examples read merge commit `3606d61` in `ponylang/ponyc`. They print the commit SHA, the root tree SHA and both parent SHAs in order, one per line.

The `create-git-commit` and `create-git-commit-oo` examples write a real commit and print its SHA. Use a test repository with an initial commit. Set `GITHUB_TOKEN` to a token with write access to Contents. Pass `OWNER REPO TREE_SHA PARENT_SHA create`. The final `create` confirms the write. Use the exact case of the owner and repository names. The OO example stops if the repository URL differs. For `TREE_SHA`, supply the SHA of the root tree for the complete snapshot. For `PARENT_SHA`, supply the SHA of the new commit’s parent. Use 40 hexadecimal digits for each SHA. Neither example moves a branch. Repository readers may see the commit and the identity GitHub records for your token.

The `create-git-tree` and `create-git-tree-oo` examples write a real tree with only `hello.txt` and `docs/index.md`. They print the tree SHA and leave all branches unchanged. Use a test repository with an initial commit. The OO example can fail to read an empty repository. Set `GITHUB_TOKEN` to a token with write access to Contents. Pass `OWNER REPO create` with the exact case of the owner and repository names. The last word confirms the write. The OO example stops if the repository URL differs.

The `create-git-blob` and `create-git-blob-oo` examples store `Hello, Pony!` as a real blob and print its SHA. Use a test repository with an initial commit. The OO example can fail to read an empty repository. Set `GITHUB_TOKEN` to a token with write access to Contents. Pass `OWNER REPO create` with the exact case of the owner and repository names. The last word confirms the write. The OO example stops if the repository URL differs. Neither example creates a commit or changes a branch.

The `create-git-tag` and `create-git-tag-oo` examples write a real tag object to a test repository. Set `GITHUB_TOKEN` to a token with write access to Contents. Pass `OWNER REPO NAME SHA MESSAGE create`. Use a name such as `v1`, the full 40-digit hexadecimal commit SHA and a nonempty message. Use public sample text. The command line and tag object can expose the message. The last word confirms the write. Use the exact case of the owner and repository names. The OO example stops if the repository URL differs. Each example prints the new object SHA. Neither publishes a reference.

The six Git reference write examples change branches. Set `GITHUB_TOKEN` to a token with write access to Contents. Some changes also need write access to Workflows. Use a disposable branch in a test repository.

- Pass `OWNER REPO heads/BRANCH SHA` to `create-git-reference` or `update-git-reference`. Supply the full 40-digit hexadecimal commit SHA. The update example only permits a fast-forward.
- Pass `OWNER REPO heads/BRANCH heads/BRANCH` to `delete-git-reference`. Repeat the branch name to confirm deletion. GitHub does not check the current SHA. You can delete a branch that someone else just moved.

The `-oo` versions take the same arguments. Use the exact case of the owner and repository names. The `-oo` examples stop if the lookup returns a different repository URL. Check the branch before you retry a failed request.

## Labels

| Example | Style | Description |
|---------|-------|-------------|
| `create-label` | Functional | Create a label on a repository |
| `create-label-oo` | OO | Same as `create-label`, chaining through `Repository.create_label()` |
| `get-label` | Functional | Fetch the `changelog - added` label from `ponylang/github_rest_api` with `GetLabel` |
| `get-label-oo` | OO | Fetch the same label with `Repository.get_label` |
| `update-label` | Functional | Rename a repository label with `UpdateLabel` |
| `update-label-oo` | OO | Rename a repository label with `Label.update` |
| `delete-label` | Functional | Delete a label from a repository |
| `delete-label-oo` | OO | Same as `delete-label`, chaining through `Repository.delete_label()` |
| `delete-label-from-label-oo` | OO | Delete a repository label through `Label.delete` |
| `get-issue-labels` | Functional | List labels on `ponylang/github_rest_api` pull request #269 with `GetIssueLabels` |
| `get-issue-labels-oo` | OO | List the same labels with `Issue.get_labels` |
| `add-issue-labels` | Functional | Add a label to an issue or pull request with `AddIssueLabels` |
| `add-issue-labels-oo` | OO | Add a label to an issue or pull request with `Issue.add_labels` |
| `set-issue-labels` | Functional | Set a single label and detach all others with `SetIssueLabels` |
| `set-issue-labels-oo` | OO | Set a single label and detach all others with `Issue.set_labels` |
| `remove-issue-label` | Functional | Detach one label from an issue or pull request with `RemoveIssueLabel` |
| `remove-issue-label-oo` | OO | Detach one label from an issue or pull request with `Issue.remove_label` |
| `remove-all-issue-labels` | Functional | Remove all labels from an issue or pull request with `RemoveAllIssueLabels` |
| `remove-all-issue-labels-oo` | OO | Remove all labels from an issue or pull request with `Issue.remove_all_labels` |
| `standard-pony-labels` | Functional | Creates the standard set of labels used by ponylang projects |

The `add-issue-labels`, `set-issue-labels` and `remove-issue-label` examples and their `-oo` counterparts change real assignments on an issue or pull request. Set `GITHUB_TOKEN` to a personal access token with write access. Pass the owner, repository name, issue or pull request number and one label name. The set examples remove every other label from that issue or pull request. The remove examples leave the repository label intact.

The `update-label`, `update-label-oo`, `delete-label-from-label-oo`, `remove-all-issue-labels`, and `remove-all-issue-labels-oo` examples change real GitHub data. Set `GITHUB_TOKEN` to a personal access token with write access. Pass `OWNER REPO NAME NEW_NAME` to `update-label` and `update-label-oo`, `OWNER REPO NAME` to `delete-label-from-label-oo`, and `OWNER REPO NUMBER` to `remove-all-issue-labels` and `remove-all-issue-labels-oo`. By contrast, `create-label` and `create-label-oo` take `--owner`, `--repo`, `--name`, `--color`, `--description`, and `--token` options, and `delete-label` and `delete-label-oo` take `--owner`, `--repo`, `--name`, and `--token`.

Passing a pull request number to `remove-all-issue-labels` or `remove-all-issue-labels-oo` removes all labels from that pull request. `GetIssueLabels` and `Issue.get_labels` work on pull requests as well, as `get-issue-labels` and `get-issue-labels-oo` demonstrate on pull request #269.

## Releases

| Example | Style | Description |
|---------|-------|-------------|
| `get-latest-release` | Functional | Fetch the latest release with `GetLatestRelease` |
| `get-latest-release-oo` | OO | Fetch the latest release with `Repository.get_latest_release` |
| `get-release-by-tag` | Functional | Fetch the release for tag `0.16.0` with `GetReleaseByTag` |
| `get-release-by-tag-oo` | OO | Fetch the release for tag `0.16.0` with `Repository.get_release_by_tag` |
| `get-release` | Functional | Fetch release `477082707` by ID with `GetRelease` |
| `get-release-oo` | OO | Fetch release `477082707` by ID with `Repository.get_release` |
| `get-repository-releases` | Functional | List the first page of releases with `GetRepositoryReleases` |
| `get-repository-releases-oo` | OO | List the first page of releases with `Repository.get_releases` |
| `generate-release-notes` | Functional | Preview release notes with `GenerateReleaseNotes` |
| `generate-release-notes-oo` | OO | Preview release notes with `Repository.generate_release_notes` |
| `create-release` | Functional | Create a release on a repository |
| `create-release-oo` | OO | Same as `create-release`, chaining through `Repository.create_release()` |
| `update-release` | Functional | Change a release display name with `UpdateRelease` |
| `update-release-oo` | OO | Change a release display name with `Release.update` |
| `delete-release` | Functional | Permanently delete a release with `DeleteRelease` |
| `delete-release-oo` | OO | Permanently delete a release with `Release.delete` |
| `get-release-assets` | Functional | List assets attached to `ponylang/ponyc` release `443423506` with `GetReleaseAssets` |
| `get-release-assets-oo` | OO | List the same release assets with `Release.get_assets` |
| `get-release-asset` | Functional | Fetch metadata for `ponylang/ponyc` asset `740854251` with `GetReleaseAsset` |
| `get-release-asset-oo` | OO | Fetch metadata for the same asset with `Repository.get_release_asset` |
| `download-release-asset` | Functional | Download a Corral checksum file with `DownloadReleaseAsset` |
| `download-release-asset-oo` | OO | Fetch the asset metadata and download the same file with `Asset.download` |
| `upload-release-asset` | Functional | Upload text as a release asset with `UploadReleaseAsset` |
| `upload-release-asset-oo` | OO | Upload text as a release asset with `Release.upload_asset` |
| `update-release-asset` | Functional | Rename a release asset with `UpdateReleaseAsset` |
| `update-release-asset-oo` | OO | Rename a release asset with `Asset.update` |
| `delete-release-asset` | Functional | Permanently delete a release asset with `DeleteReleaseAsset` |
| `delete-release-asset-oo` | OO | Permanently delete a release asset with `Asset.delete` |

The `generate-release-notes` and `generate-release-notes-oo` examples print the size of the proposed Markdown body in bytes. GitHub does not save the notes or create a release. Set `GITHUB_TOKEN` to a token with write access to Contents. Pass `OWNER REPO TAG` for an existing tag. Match the case of the owner and repository names. The OO example stops if the release URL differs from the expected template.

The release update and delete examples change real GitHub releases. Set `GITHUB_TOKEN` to a personal access token with write access. For `update-release` and `update-release-oo`, pass the owner, repository name, release ID, and replacement name as positional arguments. For `delete-release` and `delete-release-oo`, pass the owner, repository name, and release ID. Obtain the numeric release ID from `Release.id` or the end of the release's API `url` (the web URL uses the tag name instead). Deleting a release leaves the Git tag in the repository.

The download examples fetch public asset `394959223` from `ponylang/corral`. They create a temporary directory in the current directory, print the checksum and remove the directory. Run them from a writable directory.

The upload examples add a file to a real release. Set `GITHUB_TOKEN` to a personal access token with write access. Pass the owner, repository name, numeric release ID, file name and text to upload. Use a new file name. The examples upload the text itself and print the browser download URL. Use public sample text because the command line and release can expose it.

The release asset update and delete examples change real GitHub release assets. Set `GITHUB_TOKEN` to a personal access token with write access. For `update-release-asset` and `update-release-asset-oo`, pass the owner, repository name, asset ID, and replacement file name as positional arguments. For `delete-release-asset` and `delete-release-asset-oo`, pass the owner, repository name, and asset ID. Obtain the numeric asset ID from `Asset.id` or the end of `Asset.url`.

## Milestones

| Example | Style | Description |
|---------|-------|-------------|
| `get-repository-milestones` | Functional | List open and closed milestones for `ponylang/ponyc` with `GetRepositoryMilestones` |
| `get-repository-milestones-oo` | OO | List the same milestones with `Repository.get_milestones` |
| `get-milestone` | Functional | Fetch `ponylang/ponyc` milestone #1 with `GetMilestone` |
| `get-milestone-oo` | OO | Fetch `ponylang/ponyc` milestone #1 with `Repository.get_milestone` |
| `get-milestone-labels` | Functional | List labels for every issue in `ponylang/ponyc` milestone #1 with `GetMilestoneLabels` |
| `get-milestone-labels-oo` | OO | List the same labels with `Milestone.get_labels` |
| `create-milestone` | Functional | Create a milestone with `CreateMilestone` |
| `create-milestone-oo` | OO | Create a milestone with `Repository.create_milestone` |
| `update-milestone` | Functional | Change a milestone title with `UpdateMilestone` |
| `update-milestone-oo` | OO | Change a milestone title with `Milestone.update` |
| `delete-milestone` | Functional | Permanently delete a milestone with `DeleteMilestone` |
| `delete-milestone-oo` | OO | Permanently delete a milestone with `Milestone.delete` |

The milestone create, update, and delete examples change real GitHub milestones. Set `GITHUB_TOKEN` to a personal access token with write access. Pass `OWNER REPO TITLE` to `create-milestone` and `create-milestone-oo`, `OWNER REPO NUMBER TITLE` to `update-milestone` and `update-milestone-oo`, and `OWNER REPO NUMBER` to `delete-milestone` and `delete-milestone-oo`.
