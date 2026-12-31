use "pony_test"
use "promises"
use req = "request"

primitive \nodoc\ _TestDeleteIssueFieldValue
  fun tests(test: PonyTest) =>
    test(_TestInvalidPathSegmentError[req.Deleted](
      "delete-issue-field-value/owner",
      "Owner cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteIssueFieldValue("", "r", 42, 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "delete-issue-field-value/repo",
      "Repository cannot be empty, \".\", or \"..\"",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteIssueFieldValue("o", "..", 42, 7, creds)
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "delete-issue-field-value/query",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid?x", creds)?
            .delete_field_value(7)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidPathSegmentError[req.Deleted](
      "delete-issue-field-value/fragment",
      "Expected a repository URL without a query or fragment",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        try
          _IssueAssigneeTests.issue("https://example.invalid#x", creds)?
            .delete_field_value(7)
        else
          Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
        end
      } val))
    test(_TestInvalidWriteTemplate[req.Deleted](
      "delete-issue-field-value/template",
      {(creds: req.Credentials): Promise[req.DeletedOrError] =>
        DeleteIssueFieldValue._apply_at("https://bad{", "o", "r", 42, 7, creds)
      } val))
    _response(test, "54202", false, 204)
    _response(test, "54203", true, 204)
    _response(test, "54204", false, 404)
    _response(test, "54205", true, 404)
    _response(test, "54206", false, 200)
    _response(test, "54207", true, 200)

  fun _response(test: PonyTest, port: String, oo: Bool, status: U16) =>
    let prefix = if oo then "oo/" else "primitive/" end
    let base_path = if oo then "/mock" else "/repos/o/r" end
    test(_TestActionsDeletion(
      "delete-issue-field-value/" + prefix + status.string(),
      port,
      base_path + "/issues/42/issue-field-values/7",
      status,
      {(base: String, creds: req.Credentials)(oo)
        : Promise[req.DeletedOrError]
      =>
        if oo then
          try
            _IssueAssigneeTests.issue(base + "/mock", creds)?
              .delete_field_value(7)
          else
            Promise[req.DeletedOrError] .> apply(req.ConversionFailed)
          end
        else
          DeleteIssueFieldValue._apply_at(base, "o", "r", 42, 7, creds)
        end
      } val))
