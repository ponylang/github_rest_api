## Fail conversion when an optional field has the wrong type

Some optional fields fell back to their default when the response sent a value of the wrong type, the same as when the field was missing. A gist with `"comments_enabled": "false"` converted with `comments_enabled` set to `true`. A nested object that failed to convert, such as a gist's `owner`, became `None` without an error.

Now a present value of the wrong type, or a nested object that fails to convert, fails the conversion and the request fails with a `RequestError`, as it already did for required fields. A missing field or a `null` value still gives the same default as before. The affected fields are `Gist.owner` and `comments_enabled`; `GistFile.content`, `encoding`, and `truncated`; the `user` of `GistComment` and `GistCommit`; and `Repository.organization`, `network_count`, and `subscribers_count`.
