## Find pull requests by branch and join their conversations

You can now list pull requests with `GetRepositoryPullRequests` or `Repository.get_pull_requests()`. Both return a promise that resolves to a page of pull requests or a `RequestError`. For example, to find open pull requests that target `main`, with the most recently updated first, use

```pony
repo.get_pull_requests(where base = "main", sort = SortByUpdated)
```

Set `head` to an owner and branch such as `"octocat:fix"` to filter by source branch. Use `StateClosed` or `StateAll` to include closed pull requests.

Each `PullRequest` now has `get_comments()` and `create_comment(text)` for the conversation on the pull request. Inline review comments use a separate API.
