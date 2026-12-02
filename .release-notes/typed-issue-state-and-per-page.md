## Use typed IssueState and PerPage for issue list operations

We replaced the `state: String = "open"` and `per_page: (I64 | None) = None` parameters on `GetRepositoryIssues.apply` and `Repository.get_issues` with `state: IssueState = StateOpen` and `per_page: (PerPage | None) = None`.

`IssueState` is `(StateOpen | StateClosed | StateAll)`, matching `IssueSort` and `SortDirection`. Passing an invalid state is now a compile error instead of a runtime HTTP 422 from GitHub. `PerPage` is a `constrained_types` `Constrained[U64, PerPageValidator]` value. `MakePerPage` takes a `U64` and returns `PerPage` for values from 1 to 100 inclusive or `ValidationFailure` for any other value, rejecting out-of-range page sizes before you send a request.

Callers that omit `state` and either omit `per_page` or pass `per_page = None` need no change. Callers that pass `state` must pass `StateOpen`, `StateClosed`, or `StateAll`. Callers that pass a page size for `per_page` must construct a `PerPage` with `MakePerPage`.

Before:

```pony
use gh = "github_rest_api"

gh.GetRepositoryIssues(
  "ponylang",
  "ponyc",
  creds
  where state = "closed", per_page = 50)
```

After:

```pony
use ct = "constrained_types"
use gh = "github_rest_api"

let per_page: gh.PerPage =
  match \exhaustive\ gh.MakePerPage(50)
  | let pp: gh.PerPage => pp
  | let e: ct.ValidationFailure =>
    for msg in e.errors().values() do
      env.err.print(msg)
    end
    return
  end
gh.GetRepositoryIssues(
  "ponylang",
  "ponyc",
  creds
  where state = gh.StateClosed, per_page = per_page)
```
