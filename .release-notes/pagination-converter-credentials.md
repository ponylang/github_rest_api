## Take credentials only from apply in the pagination converters

`PaginatedListJSONConverter` and `PaginatedSearchJSONConverter` took credentials twice: once when you created the converter and once when you called `apply`. `apply` converted the items with its own credentials, but the page's `prev_page()` and `next_page()` fetched with the constructor's credentials. Passing different credentials in the two places gave a page whose items made their own requests with one account while `prev_page()` and `next_page()` used another.

The constructors no longer take credentials. `prev_page()` and `next_page()` now use the credentials passed to `apply`, as the item conversion already did. Code that creates either converter must drop the credentials argument. Code that only calls the library's operations, such as `GetRepositoryIssues` or `SearchIssues`, needs no change.

Before:

```pony
let converter = PaginatedListJSONConverter[Issue](creds, IssueJSONConverter)
```

After:

```pony
let converter = PaginatedListJSONConverter[Issue](IssueJSONConverter)
```

`PaginatedSearchJSONConverter` changes the same way.
