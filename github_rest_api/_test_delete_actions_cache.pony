use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _TestDeleteActionsCache
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[req.Deleted](
      "cache-delete/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteActionsCache._apply_at(
          "https://example.invalid", "", "r", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "cache-delete/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteActionsCache._apply_at(
          "https://example.invalid", "o", "..", 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "cache-delete/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid?x", creds)?
            .delete_actions_cache(7)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "cache-delete/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _WorkflowDispatchTests.repo("https://example.invalid#x", creds)?
            .delete_actions_cache(7)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "cache-delete/template",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteActionsCache._apply_at("https://bad{", "o", "r", 7, creds)
      } val))
    _response(test, "51810", false, 204)
    _response(test, "51811", true, 204)
    _response(test, "51812", false, 404)
    _response(test, "51813", true, 404)
    _response(test, "51814", false, 200)
    _response(test, "51815", true, 200)

  fun _response(test: PonyTest, port: String, oo: Bool, status: U16) =>
    let prefix = if oo then "oo/" else "primitive/" end
    let base_path = if oo then "/mock" else "/repos/o/r" end
    test(_TestActionsDeletion(
      "cache-delete/" + prefix + status.string(),
      port,
      base_path + "/actions/caches/7",
      status,
      {(base: String, creds: req.Credentials)(oo)
        : Promise[req.DeletedOrError]
      =>
        if oo then
          try
            _WorkflowDispatchTests.repo(base, creds)?.delete_actions_cache(7)
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        else
          DeleteActionsCache._apply_at(base, "o", "r", 7, creds)
        end
      } val))
