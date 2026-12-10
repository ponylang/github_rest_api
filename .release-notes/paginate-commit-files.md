## Return a commit's changed files as a paginated list

GitHub returns a commit's changed files in pages of up to 300. `GetCommit` and `Repository.get_commit()` kept only the first page, so a commit that changed more than 300 files came back with 300 of them and no sign that more existed.

`Commit.files` is now a `PaginatedList[CommitFile]`, like the library's other lists. Read `results` for the current page and call `next_page()` for the next one; `next_page()` returns `None` on the last page. GitHub lists no more than 3000 of a commit's files, so when the pages hold 3000 files in total, the commit can have more that GitHub does not list. The `get-commit` and `get-commit-oo` examples follow every page.

When the response to `next_page()` or `prev_page()` holds a different commit, the Promise resolves to `ConversionFailed`. That happens when you fetch a commit by a branch or tag name and the name moves to another commit before you fetch the next page. Fetch by SHA to avoid it.

Before:

```pony
for f in commit.files.values() do
  env.out.print(f.filename)
end
```

After:

```pony
for f in commit.files.results.values() do
  env.out.print(f.filename)
end
// This loop reads only the first page. commit.files.next_page() returns a
// Promise for the next page, or None on the last page; the get-commit
// example follows every page.
```

`CommitJSONConverter` needs the response's `Link` header to give `files` its next and previous pages, so it is no longer a `JSONConverter[Commit]`. Its `apply` takes the header between the JSON and the credentials. Code that built a `ResultReceiver[Commit]` from it for `JSONRequester` can call `GetCommit.by_url` instead.

Before:

```pony
let commit = CommitJSONConverter(json, creds)?
```

After:

```pony
let commit = CommitJSONConverter(json, link_header, creds)?
```

`Commit.create` takes the files as a `PaginatedList[CommitFile]` instead of an `Array[CommitFile] val`. Take that list from an existing `Commit`, or convert a JSON array of files with `PaginatedListJSONConverter[CommitFile](CommitFileJSONConverter)` and an empty `Link` header.
