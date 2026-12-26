## Read the status of each file in a pull request

Use `file.status` to distinguish a new file from an edit to an existing file. For example, to print only new files on a page from `GetPullRequestFiles` or `PullRequest.get_files()`, use the following loop.

```pony
for file in page.results.values() do
  if file.status == "added" then
    env.out.print(file.filename)
  end
end
```

If you construct a `PullRequestFile` yourself, supply the status as the third argument. If you pass JSON to `PullRequestFileJSONConverter`, include a `status` string in each file object.

Before

```pony
let file = PullRequestFile(creds, "README.md")
```

After

```pony
let file = PullRequestFile(creds, "README.md", "modified")
```
