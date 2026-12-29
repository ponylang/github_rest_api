## List repository topics

You can now check which topics describe a repository. Call `GetRepositoryTopics("ponylang", "ponyc", creds)` or `repo.get_topics()` if you already have a `Repository`.

Both calls return a promise. On success, you get a `PaginatedList[String]`. Its `results` array holds the topic names in the order GitHub returned them. Use `next_page()` to fetch more names.
