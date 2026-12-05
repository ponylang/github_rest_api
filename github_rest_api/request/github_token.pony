use ct = "constrained_types"

primitive GitHubTokenValidator is ct.Validator[String]
  """
  Validates a GitHub token against the RFC 6750 `b64token` grammar: one or
  more of `A-Z`, `a-z`, `0-9`, `-`, `.`, `_`, `~`, `+` and `/`, followed by
  zero or more `=`. Every GitHub token format matches, for example `ghp_...`
  and `github_pat_...`.
  """
  fun apply(value: String): ct.ValidationResult =>
    """
    Returns `ValidationSuccess` when `value` matches the `b64token` grammar,
    and `ValidationFailure` otherwise. The failure message does not include
    `value`.
    """
    var i: USize = 0
    let size = value.size()
    try
      while (i < size) and _is_token_char(value(i)?) do
        i = i + 1
      end
      if i == 0 then
        return _failure()
      end
      while (i < size) and (value(i)? == '=') do
        i = i + 1
      end
    end
    if i == size then
      ct.ValidationSuccess
    else
      _failure()
    end

  fun _is_token_char(b: U8): Bool =>
    ((b >= 'A') and (b <= 'Z')) or
      ((b >= 'a') and (b <= 'z')) or
      ((b >= '0') and (b <= '9')) or
      (b == '-') or (b == '.') or (b == '_') or (b == '~') or
      (b == '+') or (b == '/')

  fun _failure(): ct.ValidationFailure =>
    recover val
      ct.ValidationFailure(
        "token must be one or more of A-Z, a-z, 0-9, '-', '.', '_', '~', " +
          "'+', '/', followed by zero or more '='; check for a trailing " +
          "newline or space")
    end

type GitHubToken is ct.Constrained[String, GitHubTokenValidator]
  """
  A GitHub token that matches the RFC 6750 `b64token` grammar, so it contains
  no byte that can break the `Authorization` header line. Construct with
  `MakeGitHubToken`.
  """

type MakeGitHubToken is ct.MakeConstrained[String, GitHubTokenValidator]
  """
  Validates a `String` and returns `GitHubToken` when it matches the RFC 6750
  `b64token` grammar, or `ValidationFailure` otherwise.
  """
