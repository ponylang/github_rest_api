## Find releases by tag or ID, get the latest release, and list releases

You can now fetch a release to read its notes or find downloadable assets. Ask GitHub for the latest published release, look up a specific version, or page through the release history.

```pony
GetLatestRelease("ponylang", "github_rest_api", creds)
GetReleaseByTag("ponylang", "github_rest_api", "0.16.0", creds)
GetRelease("ponylang", "github_rest_api", 477082707, creds)
GetRepositoryReleases("ponylang", "github_rest_api", creds)
```

If you already have a `Repository`, use its methods for the same lookups.

```pony
repo.get_latest_release()
repo.get_release_by_tag("0.16.0")
repo.get_release(477082707)
repo.get_releases()
```
