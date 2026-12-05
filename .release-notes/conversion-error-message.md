## Stop copying the response into conversion error messages

When a response could not be converted to the expected model, the request failed with a `RequestError` whose `message` held the whole response JSON, for example `Unable to convert json for [{"body": ...}]`. A caller that logged the message could log private issue bodies, comments, or gist contents, including other items on the same page.

The request now fails with `ConversionFailed`, whose `message()` is `Unable to convert json response`. It no longer includes any part of the response.
