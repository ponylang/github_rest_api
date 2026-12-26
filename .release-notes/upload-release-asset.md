## Upload release assets

You can now attach a file to a GitHub release. Pass the file name and bytes to `UploadReleaseAsset` or call `upload_asset` on a `Release`. Both return a promise for the new `Asset` or a request error.

```pony
release.upload_asset("version.txt", "1.2.3".array(), "Version")
```

The optional third argument to `upload_asset` sets the display label. The upload uses `application/octet-stream`. Allow memory for several file-sized buffers per upload, including TLS buffers. The 60-second deadline includes the upload. GitHub can process the request even after a timeout. Check the name, size and state of the assets on the release before retrying.

Use `JSONRequester.post_binary` in the `request` package for binary uploads that return HTTP 201 with a JSON response.
