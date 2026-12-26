## Allow five minutes for binary uploads

A binary upload can take longer than the usual 60 seconds. `UploadReleaseAsset`, `Release.upload_asset` and `JSONRequester.post_binary` have a 300-second deadline. The connection can still close after 60 seconds without activity.

The message for `RequestTimedOut` changed from “Request did not complete within 60 seconds” to “Request deadline exceeded” for all operations. If you check the text to detect a timeout, check the error type instead.

Before

```pony
if err.message() == "Request did not complete within 60 seconds" then
  env.err.print("Timed out")
end
```

After

```pony
if err is RequestTimedOut then
  env.err.print("Timed out")
end
```
