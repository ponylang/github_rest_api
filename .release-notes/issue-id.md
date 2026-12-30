## Expose the issue ID

`issue.id` is the numeric issue ID. To add a sub-issue, put the parent's `number` in the URL and the child's `id` in the `sub_issue_id` field of the request body. Continue to use `issue.number` to look up an issue in its repository.

If you construct an `Issue` yourself, pass the ID before the number. Both arguments have type `I64`. You can name them to make the order clear.

Before

```pony
let issue = Issue(
  creds, url, repository_url, labels_url, comments_url, events_url,
  html_url, number, title, user, labels, state, body)
```

After

```pony
let issue = Issue(
  creds, url, repository_url, labels_url, comments_url, events_url,
  html_url where id' = id, number' = number, title' = title,
  user' = user, labels' = labels, state' = state, body' = body)
```

If you supply JSON to `IssueJSONConverter`, include an integer `id` in each issue object. A missing or malformed ID causes conversion to fail.
