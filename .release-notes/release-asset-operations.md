## List, inspect, update, and delete release assets

You can now list a release's assets as a paginated list with `GetReleaseAssets` or `Release.get_assets()`. Use `MakePerPage` to set the page size and `next_page()` to fetch additional pages when a release has more assets than the inline `Release.assets` array.

```pony
GetReleaseAssets(owner, repo, release_id, creds)
release.get_assets()
```

Use `GetReleaseAsset` or `Repository.get_release_asset()` to fetch metadata for a single asset by its numeric ID. Both return an `Asset` rather than the file bytes. Use `Asset.browser_download_url` to download public release assets. For private repositories, request `Asset.url` with `Accept: application/octet-stream` outside this library. GitHub responds with a redirect to a download URL; do not forward the `Authorization` header across that redirect.

```pony
GetReleaseAsset(owner, repo, asset_id, creds)
repo.get_release_asset(asset_id)
```

You can now rename an asset or change its display label with `UpdateReleaseAsset` or `Asset.update()`, omitting fields you want to leave unchanged. Use `DeleteReleaseAsset` or `Asset.delete()` to remove an asset from its release.

```pony
UpdateReleaseAsset(owner, repo, asset_id, creds where name = "app.tar.gz", label = "Linux binary")
asset.update(where new_name = "app.tar.gz", new_label = "Linux binary")

DeleteReleaseAsset(owner, repo, asset_id, creds)
asset.delete()
```
