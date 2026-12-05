## Accept null values in Release, User, and License fields

GitHub's API description allows six fields to be `null` that the library required to be strings: a release's `name`, `body`, and `published_at`, a user's `gravatar_id`, and a license's `url` and `spdx_id`. A response with `null` in any of them failed to convert, and the request failed with a `RequestError`. A `null` `gravatar_id` in a user made every model that requires that user fail to convert, such as a repository's `owner` or an issue's `user`.

These fields are now `(String | None)`, and `None` stands for `null`. A release's `body` is also `None` when the response leaves it out.

A repository whose license GitHub can't identify used to come back with `license` set to `None`, because GitHub's "Other" license has a `null` `url`. Now `license` holds that license, with `name` set to `"Other"` and `url` set to `None`.

Code that reads one of these fields has to handle `None`:

Before:

```pony
env.out.print(release.name)
```

After:

```pony
match release.name
| let name: String => env.out.print(name)
| None => env.out.print("(untitled)")
end
```

The constructors of `Release`, `User`, and `License` also accept `None` for these parameters. Existing calls that pass a `String` still compile.
