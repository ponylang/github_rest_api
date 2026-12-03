use ct = "constrained_types"
use req = "request"

primitive \nodoc\ _TestToken
  fun apply(value: String): req.GitHubToken ? =>
    match \exhaustive\ req.MakeGitHubToken(value)
    | let t: req.GitHubToken => t
    | let _: ct.ValidationFailure => error
    end
