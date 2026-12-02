use ct = "constrained_types"

primitive PerPageValidator is ct.Validator[U64]
  """
  Validates a `per_page` page size, accepting values from 1 to 100 inclusive.
  """
  fun apply(value: U64): ct.ValidationResult =>
    """
    Returns `ValidationSuccess` when `value` is between 1 and 100 inclusive,
    and `ValidationFailure` otherwise.
    """
    if (value >= 1) and (value <= 100) then
      ct.ValidationSuccess
    else
      recover val
        ct.ValidationFailure("per_page must be between 1 and 100")
      end
    end

type PerPage is ct.Constrained[U64, PerPageValidator]
  """
  A validated page size between 1 and 100 inclusive for paginated operations.
  Construct with `MakePerPage`.
  """

type MakePerPage is ct.MakeConstrained[U64, PerPageValidator]
  """
  Validates a `U64` and returns `PerPage` for values from 1 to 100 inclusive
  or `ValidationFailure` otherwise.
  """
