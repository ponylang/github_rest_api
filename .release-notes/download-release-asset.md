## Download release assets to a file

Use `DownloadReleaseAsset` or `Asset.download` to write a release asset to a file without holding the whole file in memory. Pass an empty, writable file at position zero with no queued writes. Give the downloader exclusive access to the file. It closes the file before the promise resolves.

```pony
let file = recover iso File(path) end
asset.download(consume file).next[None]({(result: DownloadResult) =>
  match result
  | let bytes: USize => env.out.print(bytes.string() + " bytes")
  | let e: (RequestError | DownloadWriteFailed) => env.err.print(e.message())
  end
})
```

Use a new file in a private directory. The path needs `FileStat` and `FileSeek` capabilities. Discard the file on failure. On success, check the byte count and verify the checksum before using the file.

The downloader accepts up to 2 GiB and has a 300-second deadline. It sends the bearer token only on the first request. It follows redirects on the same origin and to GitHub’s HTTPS download host, `release-assets.githubusercontent.com`. After a redirect, the downloader omits error bodies so they cannot expose signed URLs.

The `request` package provides `BinaryRequester.get` for downloads from trusted API URLs.
