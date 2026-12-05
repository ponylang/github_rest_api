## Return issue comments and pull request files as paginated lists

`GetIssueComments`, `GetPullRequestFiles`, `Issue.get_comments()`, and `PullRequest.get_files()` made one request and returned that page as an array. GitHub returns these lists in pages, so an issue with more comments than fit on one page, or a pull request with more changed files, came back incomplete with no sign that more existed.

They now return a `PaginatedList`, like the library's other list operations. Read `results` for the current page and call `next_page()` to fetch the next one; `next_page()` returns `None` on the last page. Code that needs every comment or file must keep following `next_page()` until it returns `None`, as the `get-issue-comments` and `get-pull-request-files` examples do.

Before:

```pony
GetIssueComments(owner, repo, number, creds)
  .next[None]({(r: IssueCommentsOrError) =>
    match r
    | let comments: Array[IssueComment] val =>
      for c in comments.values() do env.out.print(c.body) end
    end
  })
```

After:

```pony
GetIssueComments(owner, repo, number, creds)
  .next[None]({(r: (PaginatedList[IssueComment] | RequestError)) =>
    match r
    | let page: PaginatedList[IssueComment] =>
      for c in page.results.values() do env.out.print(c.body) end
      // page.next_page() returns a Promise for the next page, or None on the
      // last page
    end
  })
```

`GetPullRequestFiles` and `PullRequest.get_files()` change the same way with `PaginatedList[PullRequestFile]`.

These single-page array types and converters are removed: `IssueComments`, `IssueCommentsOrError`, `IssueCommentsJSONConverter`, `PullRequestFiles`, `PullRequestFilesOrError`, and `PullRequestFilesJSONConverter`. `PullRequestFileJSONConverter` is new and converts a single file object, the way `IssueCommentJSONConverter` converts a single comment. Code that used a removed array converter with its own request can call `GetIssueComments.by_url` or `GetPullRequestFiles.by_url` instead, or build a `PaginatedListJSONConverter` from `IssueCommentJSONConverter` or `PullRequestFileJSONConverter`.
