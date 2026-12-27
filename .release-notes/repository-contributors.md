## List repository contributors

Use `GetRepositoryContributors` or `Repository.get_contributors` to list contributors in descending order of commit count. GitHub can return data that is a few hours old.

```pony
repo.get_contributors(where include_anonymous = true)
```

Anonymous entries can include an author name and email address. Omit `include_anonymous` to request the default list. An empty repository gives an empty page.
